import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:quran/quran.dart' as quran;
import 'package:uuid/uuid.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/progress/progress_rules.dart';
import '../../entities/quiz/quiz_rules.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../entities/quiz/surah_test.dart';
import '../../repositories/quiz/epreuve_repository.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/quiz_texts_repository.dart';
import '../../repositories/quiz/surah_facts_repository.dart';
import '../../repositories/quiz/surah_test_repository.dart';
import 'quiz_review_variants.dart';

/// One test of a surah and where the player is with it.
class SurahTestPartStatus extends Equatable {
  final SurahTestPart part;
  final int questionCount;
  final int passScore;

  /// Null before the first try.
  final SurahTestResult? result;

  /// A game of this test waits to be resumed.
  final bool inProgress;

  const SurahTestPartStatus({
    required this.part,
    required this.questionCount,
    required this.passScore,
    required this.result,
    required this.inProgress,
  });

  bool get passed => result?.passed ?? false;

  bool get reviewPending => !inProgress && (result?.reviewPending ?? false);

  @override
  List<Object?> get props => [
    part,
    questionCount,
    passScore,
    result,
    inProgress,
  ];
}

/// The test of a surah: one part, or several for a long one.
class SurahTestOverview extends Equatable {
  final int surah;
  final String name;
  final int verseCount;
  final List<SurahTestPartStatus> parts;

  /// When its medal was earned.
  final DateTime? medalAt;

  const SurahTestOverview({
    required this.surah,
    required this.name,
    required this.verseCount,
    required this.parts,
    required this.medalAt,
  });

  int get passedCount => parts.where((part) => part.passed).length;

  @override
  List<Object?> get props => [surah, name, verseCount, parts, medalAt];
}

class LoadSurahTestUseCase {
  final EpreuveRepository _epreuve;
  final SurahFactsRepository _facts;
  final SurahTestRepository _tests;
  final QuizProgressRepository _progress;
  final QuizRulesRepository _rules;

  LoadSurahTestUseCase(
    this._epreuve,
    this._facts,
    this._tests,
    this._progress,
    this._rules,
  );

  Future<SurahTestOverview> call(int surah) async {
    final catalog = await _epreuve.catalog();
    final rules = (await _rules.rules()).surahTest;
    final plan = SurahTestPlan(rules);
    final verses = quran.getVerseCount(surah);
    final results = {
      for (final result in await _tests.results(surah)) result.part: result,
    };
    final running = {
      for (final session in await _progress.inProgressSessions(
        QuizSessionKind.surahTest,
      ))
        session.ref,
    };
    return SurahTestOverview(
      surah: surah,
      name: (await _facts.catalog())?.names[surah] ?? quran.getSurahName(surah),
      verseCount: verses,
      medalAt: (await _tests.medals())[surah],
      parts: [
        for (final part in plan.parts(surah, verses))
          () {
            final count = plan.questionCount(
              part,
              verses,
              plan.playable(part, catalog).length,
            );
            return SurahTestPartStatus(
              part: part,
              questionCount: count,
              passScore: SurahTestRules.passScore(rules.threshold, count),
              result: results[part],
              inProgress: running.contains(part.ref),
            );
          }(),
      ],
    );
  }
}

/// Resumes the test of [SurahTestPart] in progress, or draws one. After a
/// failure the mistakes are read again first.
class StartSurahTestUseCase {
  final EpreuveRepository _epreuve;
  final SurahTestRepository _tests;
  final QuizTextsRepository _texts;
  final QuizProgressRepository _progress;
  final QuizRulesRepository _rules;
  final QuizClock _clock;
  final Random _random;
  final Uuid _uuid;

  StartSurahTestUseCase(
    this._epreuve,
    this._tests,
    this._texts,
    this._progress,
    this._rules,
    this._clock, {
    Random? random,
    Uuid uuid = const Uuid(),
  }) : _random = random ?? Random(),
       _uuid = uuid;

  Future<QuizSession> call(SurahTestPart part) async {
    final catalog = await _epreuve.catalog();
    final existing = await _progress.inProgress(
      QuizSessionKind.surahTest,
      part.ref,
    );
    if (existing != null) {
      final withdrawn = {
        for (final (i, entry) in existing.queue.indexed)
          if (i >= existing.position &&
              catalog.byId(existing.items[entry.itemIndex].questionId) == null)
            entry.itemIndex,
      };
      final kept = withdrawn.isEmpty
          ? existing
          : await _progress.removeItems(existing.id, withdrawn) ?? existing;
      if (kept.status == QuizSessionStatus.inProgress) return kept;
    }
    final results = await _tests.results(part.surah);
    if (results.any((r) => r.part == part && r.reviewPending)) {
      throw StateError('The mistakes of ${part.ref} are to read first');
    }

    final rules = await _rules.rules();
    final plan = SurahTestPlan(rules.surahTest);
    final verses = quran.getVerseCount(part.surah);
    final last = await _progress.latestSession(
      QuizSessionKind.surahTest,
      part.ref,
    );
    final drawn = plan.draw(
      part,
      verses,
      catalog,
      _random,
      previous: {
        for (final item in last?.items ?? const <QuizItem>[])
          item.link.ayah: item.context['format'] ?? 'A',
      },
    );
    final texts = await _texts.texts();
    final items = [
      for (final question in drawn)
        epreuveItem(question, catalog, texts, _random),
    ];
    final now = _clock.nowUtc();
    return _progress.createSession(
      QuizSession(
        id: _uuid.v4(),
        kind: QuizSessionKind.surahTest,
        ref: part.ref,
        contentVersion: catalog.contentVersion,
        rules: ProgressRules.from(rules),
        params: QuizGameParams.surahTest,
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
        context: {
          'threshold': rules.surahTest.threshold,
          'parts': [
            for (final other in plan.parts(part.surah, verses)) other.ref,
          ],
        },
      ),
    );
  }
}

/// The verses missed in the last test of a part, in the order of the
/// surah, to read again.
class LoadSurahTestMistakesUseCase {
  final QuizProgressRepository _progress;

  LoadSurahTestMistakesUseCase(this._progress);

  Future<List<int>> call(SurahTestPart part) async {
    final session = await _progress.latestSession(
      QuizSessionKind.surahTest,
      part.ref,
    );
    return session == null ? const [] : mistakesOf(session);
  }

  static List<int> mistakesOf(QuizSession session) => [
    for (final (i, outcome) in session.firstOutcomes.indexed)
      if (outcome == AnswerOutcome.wrong) session.items[i].link.ayah,
  ]..sort();
}
