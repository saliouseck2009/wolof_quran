import 'dart:async';
import 'dart:math';

import 'package:quran/quran.dart' as quran;
import 'package:rxdart/rxdart.dart';
import 'package:uuid/uuid.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../../core/services/verse_completion.dart';
import '../../entities/audio_mode.dart';
import '../../entities/quiz/epreuve_catalog.dart';
import '../../entities/quiz/listening_passage.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/progress/progress_rules.dart';
import '../../entities/quiz/quiz_verse.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/epreuve_repository.dart';
import '../../repositories/quiz/listening_passage_repository.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/quiz_texts_repository.dart';
import 'quiz_review_variants.dart';

/// Time between two « Après l'écoute » cards.
const afterListeningCooldown = Duration(minutes: 30);

/// A verse asked in this window is not asked again.
const afterListeningRecentWindow = Duration(days: 7);

/// [count] questions on the verses [startAyah]..[endAyah] of [surah]: one of
/// format A then one of format B when possible, never two on the same verse,
/// none on a verse of [askedVerses] (`surah:ayah`). Fewer than [count] when
/// the passage has too few questions.
List<EpreuveReviewQuestion> drawAfterListeningQuestions({
  required EpreuveCatalog catalog,
  required int surah,
  required int startAyah,
  required int endAyah,
  required Set<String> askedVerses,
  required int count,
  required Random random,
}) {
  final candidates = [
    for (final question in catalog.ofSurah(surah))
      if (question.ayah >= startAyah &&
          question.ayah <= endAyah &&
          !askedVerses.contains('$surah:${question.ayah}'))
        question,
  ]..shuffle(random);
  final picked = <EpreuveReviewQuestion>[];
  final usedVerses = <int>{};
  void take(bool Function(EpreuveReviewQuestion) test) {
    for (final question in candidates) {
      if (picked.length >= count) return;
      if (usedVerses.contains(question.ayah) || !test(question)) continue;
      picked.add(question);
      usedVerses.add(question.ayah);
      return;
    }
  }

  // Alternate the formats, then fill with whatever is left.
  for (var i = 0; i < count; i++) {
    final format = i.isEven ? 'A' : 'B';
    final before = picked.length;
    take((question) => question.format == format);
    if (picked.length == before) take((_) => true);
  }
  return picked;
}

/// Builds the passages of « Après l'écoute » from the verses the tafsir
/// player plays to their end, and keeps the card waiting for its answers.
class AfterListeningTracker {
  AfterListeningTracker({
    required this.passages,
    required this.epreuve,
    required this.rules,
    required this.clock,
    required this.isEnabled,
    Random? random,
  }) : random = random ?? Random();

  final ListeningPassageRepository passages;
  final EpreuveRepository epreuve;
  final QuizRulesRepository rules;
  final QuizClock clock;

  /// The game is available (quiz switched on, feature and wave open).
  final Future<bool> Function() isEnabled;
  final Random random;

  final _pending = BehaviorSubject<ListeningPassage?>.seeded(null);
  StreamSubscription<VerseCompletedEvent>? _subscription;
  Future<void> _queue = Future.value();

  ({int surah, String reciterId, int start, int end})? _run;
  String? _runPassageId;

  /// The card waiting for its answers, if any.
  Stream<ListeningPassage?> get pending => _pending.stream;
  ListeningPassage? get currentPending => _pending.value;

  /// Starts following [verses]; the stored pending passage comes back.
  Future<void> start(Stream<VerseCompletedEvent> verses) async {
    await _subscription?.cancel();
    _subscription = verses.listen((event) => onVerse(event));
    await refresh();
  }

  /// Reloads the pending passage (after « Répondre » or the summary).
  Future<void> refresh() => _serialize(() async {
    try {
      _pending.add(await passages.latestPending());
    } catch (_) {
      // The quiz database is optional for the tafsir: no card.
    }
  });

  Future<void> onVerse(VerseCompletedEvent event) =>
      _serialize(() => _onVerse(event));

  Future<void> _serialize(Future<void> Function() action) {
    final next = _queue.then((_) => action());
    _queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _onVerse(VerseCompletedEvent event) async {
    // The introduction of a surah (file 000) is not a verse.
    if (event.ayah < 1) return;
    // The questions are about the explanation in Wolof.
    if (event.mode == AudioMode.arabicOnly) {
      _run = null;
      _runPassageId = null;
      return;
    }
    final run = _run;
    if (run != null &&
        run.surah == event.surah &&
        run.reciterId == event.reciterId) {
      if (event.ayah >= run.start && event.ayah <= run.end) {
        // Heard again: counted once. A run that gave no card yet (the quiz
        // was not set up, or a card had just been shown) gets another try.
        if (_runPassageId != null) return;
      } else if (event.ayah == run.end + 1) {
        _run = (
          surah: run.surah,
          reciterId: run.reciterId,
          start: run.start,
          end: event.ayah,
        );
      } else {
        _newRun(event);
      }
    } else {
      _newRun(event);
    }
    try {
      if (!await isEnabled()) return;
      await _update(event);
    } catch (_) {
      // Never let the quiz disturb the tafsir.
    }
  }

  void _newRun(VerseCompletedEvent event) {
    _run = (
      surah: event.surah,
      reciterId: event.reciterId,
      start: event.ayah,
      end: event.ayah,
    );
    _runPassageId = null;
  }

  Future<void> _update(VerseCompletedEvent event) async {
    final openId = _runPassageId;
    if (openId != null) {
      final open = await passages.passage(openId);
      if (open != null && open.status == ListeningPassageStatus.pending) {
        await _extend(open);
        return;
      }
      // Answered or replaced while the tafsir went on: a new run starts.
      _newRun(event);
    }
    final run = _run!;
    final length = run.end - run.start + 1;
    final ruleSet = await rules.rules();
    final surahEnd = run.end == quran.getVerseCount(run.surah);
    if (length < ruleSet.afterListeningMinVerses && !surahEnd) return;
    final now = clock.nowUtc();
    final last = await passages.lastCreatedAt();
    if (last != null && now.difference(last) < afterListeningCooldown) return;
    final catalog = await epreuve.catalog();
    final questions = await _draw(
      catalog,
      run,
      ruleSet.afterListeningQuestionCount,
    );
    if (questions == null) return;
    final passage = ListeningPassage(
      id: ListeningPassage.idFor(
        reciterId: run.reciterId,
        surah: run.surah,
        startAyah: run.start,
        createdAt: now,
      ),
      surah: run.surah,
      startAyah: run.start,
      endAyah: run.end,
      nextAyah: surahEnd ? null : run.end + 1,
      status: ListeningPassageStatus.pending,
      questionIds: questions,
      contentVersion: catalog.contentVersion,
      createdAt: now,
      updatedAt: now,
    );
    await passages.save(passage);
    await passages.deletePendingExcept(passage.id);
    _runPassageId = passage.id;
    _pending.add(passage);
  }

  /// The tafsir goes on before « Répondre »: the card covers the new verses
  /// and its questions are drawn again over the whole passage.
  Future<void> _extend(ListeningPassage open) async {
    final run = _run!;
    final ruleSet = await rules.rules();
    final catalog = await epreuve.catalog();
    final questions = await _draw(
      catalog,
      run,
      ruleSet.afterListeningQuestionCount,
    );
    final surahEnd = run.end == quran.getVerseCount(run.surah);
    final extended = open.copyWith(
      endAyah: run.end,
      nextAyah: surahEnd ? null : run.end + 1,
      clearNextAyah: surahEnd,
      questionIds: questions ?? open.questionIds,
      updatedAt: clock.nowUtc(),
    );
    await passages.save(extended);
    _pending.add(extended);
  }

  Future<List<String>?> _draw(
    EpreuveCatalog catalog,
    ({int surah, String reciterId, int start, int end}) run,
    int count,
  ) async {
    final asked = await passages.versesAskedSince(
      clock.nowUtc().subtract(afterListeningRecentWindow),
    );
    final picked = drawAfterListeningQuestions(
      catalog: catalog,
      surah: run.surah,
      startAyah: run.start,
      endAyah: run.end,
      askedVerses: asked,
      count: count,
      random: random,
    );
    if (picked.length < count) return null;
    return [for (final question in picked) question.id];
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _queue;
    await _pending.close();
  }
}

/// « Répondre »: the game on the passage, its questions fixed from now on.
class StartAfterListeningUseCase {
  StartAfterListeningUseCase({
    required this.passages,
    required this.epreuve,
    required this.rules,
    required this.texts,
    required this.progress,
    required this.clock,
    Random? random,
    this.uuid = const Uuid(),
  }) : random = random ?? Random();

  final ListeningPassageRepository passages;
  final EpreuveRepository epreuve;
  final QuizRulesRepository rules;
  final QuizTextsRepository texts;
  final QuizProgressRepository progress;
  final QuizClock clock;
  final Random random;
  final Uuid uuid;

  Future<(QuizSession, ListeningPassage)> call(String passageId) async {
    final passage =
        await passages.passage(passageId) ??
        (throw StateError('Unknown passage $passageId'));
    final existing = await progress.inProgress(
      QuizSessionKind.afterListening,
      passageId,
    );
    if (existing != null) return (existing, passage);
    final catalog = await epreuve.catalog();
    final copy = await texts.texts();
    final items = [
      for (final id in passage.questionIds)
        if (catalog.byId(id) case final question?)
          epreuveItem(
            question,
            catalog,
            copy,
            random,
            // Marks « Réécouter le verset N en wolof » as the second help;
            // the game shows no verse panel.
            hint: QuizVerseHint(
              surah: question.surah,
              ayah: question.ayah,
              reason: '',
            ),
          ),
    ];
    if (items.isEmpty) throw StateError('No question for $passageId');
    final now = clock.nowUtc();
    final started = passage.status == ListeningPassageStatus.pending
        ? passage.copyWith(
            status: ListeningPassageStatus.started,
            updatedAt: now,
          )
        : passage;
    await passages.save(started);
    final session = await progress.createSession(
      QuizSession(
        id: uuid.v4(),
        kind: QuizSessionKind.afterListening,
        ref: passageId,
        contentVersion: catalog.contentVersion,
        rules: ProgressRules.from(await rules.rules()),
        params: QuizGameParams.afterListening,
        items: items,
        queue: [for (var i = 0; i < items.length; i++) QueueEntry(i)],
        position: 0,
        streak: 0,
        pendingHelp: HelpUsage.none,
        status: QuizSessionStatus.inProgress,
        result: null,
        answers: const [],
        createdAt: now,
        updatedAt: now,
      ),
    );
    return (session, started);
  }
}

/// The summary was shown: the passage leaves the home tile.
class CompleteAfterListeningUseCase {
  CompleteAfterListeningUseCase({
    required this.passages,
    required this.clock,
    required this.tracker,
  });

  final ListeningPassageRepository passages;
  final QuizClock clock;
  final AfterListeningTracker tracker;

  Future<void> call(String passageId) async {
    final passage = await passages.passage(passageId);
    if (passage != null && passage.status != ListeningPassageStatus.completed) {
      final now = clock.nowUtc();
      await passages.save(
        passage.copyWith(
          status: ListeningPassageStatus.completed,
          updatedAt: now,
          completedAt: now,
        ),
      );
    }
    await tracker.refresh();
  }
}
