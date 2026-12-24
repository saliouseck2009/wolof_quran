import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/progress/progress_rules.dart';
import '../../entities/quiz/progress/review_card.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../entities/quiz/surah_facts_catalog.dart';
import '../../repositories/quiz/mastery_repository.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/surah_facts_repository.dart';

enum SurahCollectionState { toDiscover, inProgress, completed }

/// What the player knows of one surah. A fact found once stays found: a
/// later mistake in a revision takes nothing back.
class CollectedSurah extends Equatable {
  final int surah;
  final String name;

  /// Meaning of the name, when it has a clear one.
  final String? meaning;

  /// The facts to find, in order, and whether they are.
  final Map<SurahFactKind, bool> facts;

  /// When its medal was earned: the player knows all its verses.
  final DateTime? medalAt;

  const CollectedSurah({
    required this.surah,
    required this.name,
    required this.meaning,
    required this.facts,
    this.medalAt,
  });

  int get foundCount => facts.values.where((found) => found).length;

  SurahCollectionState get state => foundCount == 0
      ? SurahCollectionState.toDiscover
      : foundCount == facts.length
      ? SurahCollectionState.completed
      : SurahCollectionState.inProgress;

  bool get completed => state == SurahCollectionState.completed;

  /// The next fact to find, null once complete.
  SurahFactKind? get missing {
    for (final entry in facts.entries) {
      if (!entry.value) return entry.key;
    }
    return null;
  }

  @override
  List<Object?> get props => [surah, name, meaning, facts, medalAt];
}

/// The 114 surahs, in order.
class SurahCollection extends Equatable {
  final List<CollectedSurah> surahs;

  const SurahCollection(this.surahs);

  int get completedCount => surahs.where((s) => s.completed).length;

  bool get isEmpty =>
      surahs.every((s) => s.state == SurahCollectionState.toDiscover);

  CollectedSurah of(int surah) => surahs.firstWhere((s) => s.surah == surah);

  @override
  List<Object?> get props => [surahs];
}

class LoadCollectionUseCase {
  final SurahFactsRepository _facts;
  final QuizProgressRepository _progress;
  final MasteryRepository? _mastery;

  LoadCollectionUseCase(this._facts, this._progress, [this._mastery]);

  /// Null when the `sourates` pack is not installed.
  Future<SurahCollection?> call() async {
    final catalog = await _facts.catalog();
    if (catalog == null) return null;
    final found = await _progress.correctKnowledgeKeys('sourate:');
    final medals = await _mastery?.medals() ?? const <int, DateTime>{};
    return SurahCollection([
      for (var surah = 1; surah <= SurahFactsCatalog.surahCount; surah++)
        CollectedSurah(
          surah: surah,
          name: catalog.names[surah] ?? '$surah',
          meaning: catalog.meanings[surah],
          medalAt: medals[surah],
          facts: {
            for (final kind in catalog.kindsOf(surah))
              kind: found.contains(kind.key(surah).value),
          },
        ),
    ]);
  }
}

/// Resumes the training in progress, or draws one: never two questions on
/// the same surah; the surahs already started first, then new ones, then
/// the complete ones. From a surah's page ([surah]), its missing fact
/// comes first.
class StartCollectionUseCase {
  static const String general = 'entrainement';

  static String refOf(int? surah) => surah == null ? general : 's$surah';

  final SurahFactsRepository _facts;
  final LoadCollectionUseCase _load;
  final QuizRulesRepository _rules;
  final QuizProgressRepository _progress;
  final QuizClock _clock;
  final Random _random;
  final Uuid _uuid;

  StartCollectionUseCase(
    this._facts,
    this._rules,
    this._progress,
    this._clock, {
    Random? random,
    Uuid uuid = const Uuid(),
  }) : _load = LoadCollectionUseCase(_facts, _progress),
       _random = random ?? Random(),
       _uuid = uuid;

  /// A mixed training waits to be resumed.
  Future<bool> hasTraining() async =>
      await _progress.inProgress(QuizSessionKind.collection, general) != null;

  Future<QuizSession> call({int? surah}) async {
    final catalog =
        await _facts.catalog() ?? (throw StateError('No sourates pack'));
    final collection = (await _load())!;
    final ref = refOf(surah);
    final existing = await _progress.inProgress(
      QuizSessionKind.collection,
      ref,
    );
    if (existing != null) {
      final kept = await _withoutWithdrawn(existing, catalog);
      // From a surah's page, the training starts with its missing fact.
      final stale =
          surah != null &&
          (kept.position > 0 ||
              kept.queue.isEmpty ||
              surahFactOf(kept.items[kept.queue.first.itemIndex]) !=
                  (surah, collection.of(surah).missing));
      if (kept.status == QuizSessionStatus.inProgress) {
        if (!stale) return kept;
        await _progress.abandon(kept.id);
      }
    }

    List<CollectedSurah> shuffled(SurahCollectionState state) => [
      for (final entry in collection.surahs)
        if (entry.state == state && entry.surah != surah) entry,
    ]..shuffle(_random);

    final rules = await _rules.rules();
    final drawn = [
      if (surah != null) collection.of(surah),
      ...shuffled(SurahCollectionState.inProgress),
      ...shuffled(SurahCollectionState.toDiscover),
      ...shuffled(SurahCollectionState.completed),
    ].where((s) => s.facts.isNotEmpty).take(rules.collectionQuestionCount);

    final items = [
      for (final entry in drawn)
        () {
          final kinds = entry.facts.keys.toList();
          final missing = [
            for (final kind in kinds)
              if (!entry.facts[kind]!) kind,
          ];
          final kind = entry.surah == surah && missing.isNotEmpty
              ? missing.first
              : (missing.isEmpty ? kinds : missing)[_random.nextInt(
                  missing.isEmpty ? kinds.length : missing.length,
                )];
          final questions = catalog.questionsOf(entry.surah, kind);
          return surahItem(
            questions[_random.nextInt(questions.length)],
            random: _random,
          );
        }(),
    ];
    final now = _clock.nowUtc();
    return _progress.createSession(
      QuizSession(
        id: _uuid.v4(),
        kind: QuizSessionKind.collection,
        ref: ref,
        contentVersion: catalog.contentVersion,
        rules: ProgressRules.from(rules),
        params: QuizGameParams.collection,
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
  }

  Future<QuizSession> _withoutWithdrawn(
    QuizSession session,
    SurahFactsCatalog catalog,
  ) async {
    final withdrawn = {
      for (final (i, entry) in session.queue.indexed)
        if (i >= session.position &&
            surahQuestionOf(session.items[entry.itemIndex], catalog) == null)
          entry.itemIndex,
    };
    if (withdrawn.isEmpty) return session;
    return await _progress.removeItems(session.id, withdrawn) ?? session;
  }
}

/// The question an item was made from, null once withdrawn.
SurahQuestion? surahQuestionOf(QuizItem item, SurahFactsCatalog catalog) {
  final (surah, kind) = surahFactOf(item);
  for (final question in catalog.questionsOf(surah, kind)) {
    if (question.id == item.questionId) return question;
  }
  return null;
}

/// The surah and fact an item is about.
(int, SurahFactKind) surahFactOf(QuizItem item) => (
  int.parse(item.context['surah']!),
  SurahFactKind.values.byName(item.context['fact']!),
);

QuizItem surahItem(
  SurahQuestion question, {
  required Random random,
  bool reformulated = false,
}) => QuizItem(
  questionId: question.id,
  knowledgeKey: question.kind.key(question.surah),
  game: 'sourates',
  reformulated: reformulated,
  question: question.question,
  choices: [...question.choices]..shuffle(random),
  explanation: question.explanation,
  link: question.link,
  hint: null,
  context: {
    'surah': '${question.surah}',
    'fact': question.kind.name,
    'names_surah': '${question.namesSurah}',
  },
);

/// A general question as frozen in a game: no surah to show with it.
QuizItem generalSurahItem(GeneralSurahFact fact, {required Random random}) =>
    QuizItem(
      questionId: fact.id,
      knowledgeKey: fact.key,
      game: 'sourates',
      reformulated: false,
      question: fact.question,
      choices: [...fact.choices]..shuffle(random),
      explanation: fact.explanation,
      link: fact.link,
      hint: null,
    );

/// The revision of a surah fact: the other wording when there is one (the
/// meaning), else the same question with its answers shuffled. Null when
/// it was withdrawn.
QuizItem? surahReviewItem(
  ReviewCard card,
  SurahFactsCatalog catalog,
  Random random,
) {
  for (final fact in catalog.general) {
    if (fact.key == card.key) return generalSurahItem(fact, random: random);
  }
  for (var surah = 1; surah <= SurahFactsCatalog.surahCount; surah++) {
    for (final kind in SurahFactKind.values) {
      if (kind.key(surah) != card.key) continue;
      final questions = catalog.questionsOf(surah, kind);
      if (questions.isEmpty) return null;
      final question = questions.firstWhere(
        (q) => q.id != card.lastQuestionId,
        orElse: () => questions.first,
      );
      return surahItem(
        question,
        random: random,
        reformulated:
            card.lastQuestionId != null && question.id != card.lastQuestionId,
      );
    }
  }
  return null;
}
