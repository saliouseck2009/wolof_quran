import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:quran/quran.dart' as quran;
import 'package:uuid/uuid.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../entities/quiz/memorisation.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/progress/knowledge_key.dart';
import '../../entities/quiz/progress/progress_rules.dart';
import '../../entities/quiz/progress/review_card.dart';
import '../../entities/quiz/quiz_texts.dart';
import '../../entities/quiz/quiz_verse.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/memorisation_repository.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/quiz_texts_repository.dart';
import '../../repositories/quiz/surah_facts_repository.dart';

/// The names of the surahs as the collection writes them.
Future<Map<int, String>> memoSurahNames(SurahFactsRepository facts) async {
  final names = (await facts.catalog())?.names ?? const {};
  return {
    for (var surah = 1; surah <= 114; surah++)
      surah: names[surah] ?? quran.getSurahName(surah),
  };
}

/// [question] frozen for a game, its choices shuffled.
QuizItem memoItem(
  MemoQuestion question,
  MemoCatalog catalog,
  Map<int, String> names,
  QuizTexts texts,
  Random random, {
  bool allInZone = false,
  bool lookAlikes = false,
}) {
  final verse = catalog.verses[question.index];
  final surahFormat = question.format == MemoFormat.surah;
  final order = [0, 1, 2]..shuffle(random);
  String name(int surah) => names[surah] ?? quran.getSurahName(surah);
  String text(String ref) {
    if (surahFormat) return name(int.parse(ref));
    final numbers = ref.split(':').map(int.parse).toList();
    return quran.getVerse(numbers[0], numbers[1]);
  }

  final arabic = quran.getVerse(verse.surah, verse.ayah);
  final previous = question.withPrevious
      ? quran.getVerse(verse.surah, verse.ayah - 1)
      : null;
  return QuizItem(
    questionId:
        'memo:${verse.ref}:${question.format.id}:'
        '${question.refs.map((ref) => ref.replaceAll(':', '.')).join(',')}',
    knowledgeKey: KnowledgeKey.memo(verse.surah, verse.ayah, question.format),
    game: 'memorisation',
    reformulated: false,
    question: texts.of(
      surahFormat
          ? QuizTextKeys.memorisationQuestionSourate
          : QuizTextKeys.memorisationQuestionSuite,
    ),
    choices: [
      for (final i in order)
        QuizChoice(text: text(question.refs[i]), correct: i == 0),
    ],
    explanation: surahFormat
        ? texts.of(QuizTextKeys.memorisationExplicationSourate, {
            'n': verse.ayah,
            'sourate': name(verse.surah),
          })
        : texts.of(QuizTextKeys.memorisationExplicationSuite, {
            'avant': verse.ref,
            'apres': question.refs.first,
          }),
    link: QuizVerseRange(
      surah: verse.surah,
      ayah: verse.ayah,
      ayahEnd: verse.ayah,
    ),
    hint: null,
    context: {
      'format': question.format.id,
      // Not `choice_refs`, which marks the verses found in a surah test.
      'memo_refs': [for (final i in order) question.refs[i]].join(','),
      if (question.withPrevious) 'previous': '${verse.surah}:${verse.ayah - 1}',
      if (allInZone) 'all_in_zone': 'true',
      if (lookAlikes) 'look_alikes': 'true',
      'revision_lead': previous == null ? arabic : '$previous\n$arabic',
      'lead_is_arabic': 'true',
    },
  );
}

/// The question last missed, asked again as it was, its choices shuffled
/// (gap 7 of the design file).
QuizItem? memoReviewItem(
  ReviewCard card,
  MemoCatalog catalog,
  Map<int, String> names,
  QuizTexts texts,
  Random random,
) {
  final key = card.key.value.split(':');
  if (key.length != 4 || key.first != 'memo') return null;
  final format = MemoFormat.fromId(key[3]);
  final index = catalog.indexOf('${key[1]}:${key[2]}');
  if (format == null || index == null) return null;
  final id = (card.lastQuestionId ?? '').split(':');
  final refs = id.length == 5
      ? [for (final ref in id[4].split(',')) ref.replaceAll('.', ':')]
      : const <String>[];
  final valid =
      refs.length == 3 &&
      refs.every(
        (ref) => format == MemoFormat.surah
            ? int.tryParse(ref) != null
            : catalog.indexOf(ref) != null,
      );
  // Without its choices, the verse is asked again within its juz.
  final zone = MemoZone(MemoZoneKind.juz, [catalog.verses[index].juz]);
  final generator = MemoGenerator(catalog);
  if (!valid &&
      format == MemoFormat.next &&
      catalog.nextCue(index) == MemoNextCue.none) {
    return null;
  }
  final question = valid
      ? MemoQuestion(
          index: index,
          format: format,
          refs: refs,
          withPrevious:
              format == MemoFormat.next &&
              catalog.nextCue(index) == MemoNextCue.withPrevious,
        )
      : format == MemoFormat.surah
      ? generator.surahQuestion(index, zone, random)
      : generator.nextQuestion(index, zone, random);
  return memoItem(question, catalog, names, texts, random);
}

/// What a memorisation game froze at its start.
class MemoGame extends Equatable {
  final MemoZone zone;
  final bool traps;

  /// Size asked for; the series can be shorter.
  final int requested;

  /// The success of the zone before the game.
  final MemoSuccess before;

  const MemoGame({
    required this.zone,
    required this.traps,
    required this.requested,
    required this.before,
  });

  factory MemoGame.of(QuizSession session) => MemoGame(
    zone: MemoZone.parse('${session.context['zone'] ?? 'tout'}'),
    traps: session.context['traps'] == true,
    requested: session.context['requested'] as int? ?? session.items.length,
    before: MemoSuccess(
      right: session.context['before_right'] as int? ?? 0,
      seen: session.context['before_seen'] as int? ?? 0,
    ),
  );

  Map<String, Object?> toContext() => {
    'zone': zone.ref,
    'traps': traps,
    'requested': requested,
    'before_right': before.right,
    'before_seen': before.seen,
  };

  @override
  List<Object?> get props => [zone, traps, requested, before];
}

/// What FunMemoZone and the home tile show.
class MemorisationOverview {
  final MemoCatalog catalog;
  final Map<int, String> names;

  /// Last answer to each verse asked, by reference.
  final Map<String, bool> lastAnswers;

  /// The game to resume, if any.
  final QuizSession? inProgress;

  /// The last game played, finished or not.
  final MemoGame? last;

  const MemorisationOverview({
    required this.catalog,
    required this.names,
    required this.lastAnswers,
    required this.inProgress,
    required this.last,
  });

  MemoSuccess success(MemoZone zone) =>
      MemoSuccess.of(zone, catalog, lastAnswers);

  /// Numbers of the zones of [kind] with a verse already asked.
  Set<int> worked(MemoZoneKind kind) => {
    for (final ref in lastAnswers.keys)
      if (catalog.indexOf(ref) case final i?) kind.numberOf(catalog.verses[i]),
  };
}

/// `memo:67:3:suite` to `67:3`, whichever format came last.
Map<String, bool> memoLastByVerse(Map<String, bool> lastByKey) {
  final result = <String, bool>{};
  for (final MapEntry(:key, :value) in lastByKey.entries) {
    final parts = key.split(':');
    if (parts.length == 4) result['${parts[1]}:${parts[2]}'] = value;
  }
  return result;
}

class LoadMemorisationUseCase {
  final MemorisationRepository _memorisation;
  final SurahFactsRepository _facts;
  final QuizProgressRepository _progress;

  LoadMemorisationUseCase(this._memorisation, this._facts, this._progress);

  /// Null when the content is not installed.
  Future<MemorisationOverview?> call() async {
    final catalog = await _memorisation.catalog();
    if (catalog == null) return null;
    final latest = await _progress.latestSession(
      QuizSessionKind.memorisation,
      StartMemorisationUseCase.ref,
    );
    return MemorisationOverview(
      catalog: catalog,
      names: await memoSurahNames(_facts),
      lastAnswers: memoLastByVerse(await _progress.lastAnswers('memo:')),
      inProgress: await _progress.inProgress(
        QuizSessionKind.memorisation,
        StartMemorisationUseCase.ref,
      ),
      last: latest == null ? null : MemoGame.of(latest),
    );
  }

  /// The zone played last and its success, for the home tile; null when
  /// none was. Does not read the text of the Quran again.
  Future<(MemoZone, MemoSuccess, Map<int, String>)?> lastZone() async {
    final latest = await _progress.latestSession(
      QuizSessionKind.memorisation,
      StartMemorisationUseCase.ref,
    );
    if (latest == null) return null;
    final overview = await call();
    if (overview == null) return null;
    final zone = MemoGame.of(latest).zone;
    final success = overview.success(zone);
    return success.seen == 0 ? null : (zone, success, overview.names);
  }
}

/// Starts a series on a zone. One game at a time: the one in progress is
/// given up (the screen asks first), its answers stay.
class StartMemorisationUseCase {
  static const String ref = 'memorisation';

  final MemorisationRepository _memorisation;
  final SurahFactsRepository _facts;
  final QuizTextsRepository _texts;
  final QuizRulesRepository _rules;
  final QuizProgressRepository _progress;
  final QuizClock _clock;
  final Random _random;
  final Uuid _uuid;

  StartMemorisationUseCase(
    this._memorisation,
    this._facts,
    this._texts,
    this._rules,
    this._progress,
    this._clock, {
    Random? random,
    Uuid uuid = const Uuid(),
  }) : _random = random ?? Random(),
       _uuid = uuid;

  /// The game in progress, or null.
  Future<QuizSession?> resume() =>
      _progress.inProgress(QuizSessionKind.memorisation, ref);

  Future<QuizSession> call({
    required MemoZone zone,
    required int count,
    required bool traps,
  }) async {
    final catalog =
        await _memorisation.catalog() ??
        (throw StateError('Memorisation pack unavailable'));
    final names = await memoSurahNames(_facts);
    final texts = await _texts.texts();
    final rules = await _rules.rules();
    final previous = await _progress.latestSession(
      QuizSessionKind.memorisation,
      ref,
    );
    final generator = MemoGenerator(catalog);
    final drawn = generator.draw(
      zone,
      count,
      _random,
      traps: traps,
      avoid: {
        if (previous != null && MemoGame.of(previous).zone == zone)
          for (final item in previous.items)
            '${item.link.surah}:${item.link.ayah}',
      },
    );
    if (drawn.isEmpty) throw StateError('No question for ${zone.ref}');
    if (previous?.status == QuizSessionStatus.inProgress) {
      await _progress.abandon(previous!.id);
    }

    final surahs = {
      for (final verse in catalog.verses)
        if (zone.contains(verse)) '${verse.surah}',
    };
    bool inZone(MemoQuestion question) => question.refs.every(
      (ref) => question.format == MemoFormat.surah
          ? surahs.contains(ref)
          : zone.contains(catalog.verses[catalog.indexOf(ref)!]),
    );
    bool lookAlikes(MemoQuestion question) => question.refs.skip(1).any((ref) {
      if (question.format == MemoFormat.next) {
        return catalog.lookAlike(question.index + 1, catalog.indexOf(ref)!);
      }
      return catalog
          .similarTo(question.index)
          .followedBy(catalog.sameStart(question.index))
          .any((i) => '${catalog.verses[i].surah}' == ref);
    });
    final items = [
      for (final question in drawn)
        memoItem(
          question,
          catalog,
          names,
          texts,
          _random,
          allInZone: inZone(question),
          lookAlikes: traps && lookAlikes(question),
        ),
    ];
    final now = _clock.nowUtc();
    return _progress.createSession(
      QuizSession(
        id: _uuid.v4(),
        kind: QuizSessionKind.memorisation,
        ref: ref,
        contentVersion: catalog.contentVersion,
        rules: ProgressRules.from(rules),
        params: QuizGameParams.memorisation,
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
        context: MemoGame(
          zone: zone,
          traps: traps,
          requested: count,
          before: MemoSuccess.of(
            zone,
            catalog,
            memoLastByVerse(await _progress.lastAnswers('memo:')),
          ),
        ).toContext(),
      ),
    );
  }
}

/// FunMemoBilan, read from a finished game.
class MemoReport extends Equatable {
  /// Right answers and questions of each surah, in the order of the Quran.
  final Map<int, (int right, int total)> bySurah;

  /// Verses taken for one another: the right one, then the one chosen.
  final List<(String, String)> confusions;

  final int mistakes;

  const MemoReport({
    required this.bySurah,
    required this.confusions,
    required this.mistakes,
  });

  static const int maxConfusions = 3;

  factory MemoReport.of(QuizSession session, MemoCatalog catalog) {
    final bySurah = <int, (int, int)>{};
    final confusions = <(String, String)>{};
    var mistakes = 0;
    for (final answer in session.answers) {
      if (answer.attempt != 1) continue;
      final item = session.items[answer.itemIndex];
      final surah = item.link.surah;
      final (right, total) = bySurah[surah] ?? (0, 0);
      bySurah[surah] = (right + (answer.outcome.isCorrect ? 1 : 0), total + 1);
      if (answer.outcome.isCorrect) continue;
      mistakes++;
      final refs = (item.context['memo_refs'] ?? '').split(',');
      if (answer.chosenIndex >= refs.length) continue;
      final chosen = refs[answer.chosenIndex];
      final shown = '$surah:${item.link.ayah}';
      if (item.context['format'] == MemoFormat.next.id) {
        final a = catalog.indexOf(refs[item.correctIndex]);
        final b = catalog.indexOf(chosen);
        if (a != null && b != null && catalog.lookAlike(a, b)) {
          confusions.add((refs[item.correctIndex], chosen));
        }
      } else {
        // The verse of the surah chosen that explains the mistake.
        final i = catalog.indexOf(shown);
        if (i == null) continue;
        for (final other
            in catalog.similarTo(i).followedBy(catalog.sameStart(i))) {
          final verse = catalog.verses[other];
          if ('${verse.surah}' == chosen && catalog.lookAlike(i, other)) {
            confusions.add((shown, verse.ref));
            break;
          }
        }
      }
    }
    return MemoReport(
      bySurah: {
        for (final surah in bySurah.keys.toList()..sort())
          surah: bySurah[surah]!,
      },
      confusions: confusions.take(maxConfusions).toList(),
      mistakes: mistakes,
    );
  }

  @override
  List<Object?> get props => [bySurah, confusions, mistakes];
}
