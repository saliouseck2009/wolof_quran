import 'dart:developer';
import 'dart:math' hide log;

import 'package:uuid/uuid.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/progress/progress_rules.dart';
import '../../entities/quiz/quiz_rules.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/recits_repository.dart';
import '../../repositories/quiz/surah_facts_repository.dart';
import 'collection_usecases.dart';
import 'question_pool.dart';
import 'quiz_game_usecases.dart';

/// How a challenge ends. Each mode has its own record.
enum ChallengeMode {
  /// « 3 vies ».
  lives('3_vies'),

  /// « Sans faute »: the first mistake ends it.
  flawless('sans_faute');

  /// Ref of its games.
  final String id;

  const ChallengeMode(this.id);

  static ChallengeMode fromId(String id) =>
      values.firstWhere((mode) => mode.id == id, orElse: () => lives);
}

/// A challenge, read from its saved game.
class ChallengeGame {
  final QuizSession session;

  const ChallengeGame.of(this.session);

  ChallengeMode get mode => ChallengeMode.fromId(session.ref);

  QuestionTheme get theme =>
      QuestionTheme.fromId(session.context['theme'] as String?);

  /// Seconds to answer; null without the timer.
  int? get timerSeconds => session.context['timer_s'] as int?;

  /// The record of the mode when the game started; 0 when there was none.
  int get record => session.context['record'] as int? ?? 0;

  int get lives => session.params.lives ?? 1;

  int get mistakes => session.answers.length - score;

  int get livesLeft => max(0, lives - mistakes);

  int get score => session.correctAnswers;

  bool get isNewRecord => score > record;

  /// Right answers still missing to beat the record.
  int get toBeat => max(0, record + 1 - score);

  /// Every question of the theme was played.
  bool get wentThrough =>
      session.isCompleted &&
      livesLeft > 0 &&
      session.queue.length == session.items.length;

  /// The surahs this game completed, from the collection as it is now.
  List<CollectedSurah> completedSince(SurahCollection collection) {
    final before = {...?(session.context['completed'] as List?)};
    return [
      for (final surah in collection.surahs)
        if (surah.completed && !before.contains(surah.surah)) surah,
    ];
  }

  /// Average time of an answer, null when it was never measured.
  Duration? get averageTime {
    final times = [for (final answer in session.answers) ?answer.durationMs];
    if (times.isEmpty) return null;
    return Duration(
      milliseconds: times.reduce((a, b) => a + b) ~/ times.length,
    );
  }

  /// The questions missed, in the order they were asked.
  List<QuizItem> get missed => [
    for (final answer in session.answers)
      if (!answer.outcome.isCorrect) session.items[answer.itemIndex],
  ];
}

/// What the start page shows.
class ChallengeOverview {
  /// Modes never scored are absent.
  final Map<ChallengeMode, int> records;
  final QuizRules rules;

  /// Names of the surahs, as the questions write them.
  final Map<int, String> names;

  const ChallengeOverview({
    required this.records,
    required this.rules,
    required this.names,
  });
}

class LoadChallengeUseCase {
  final SurahFactsRepository _facts;
  final QuizProgressRepository _progress;
  final QuizRulesRepository _rules;

  LoadChallengeUseCase(this._facts, this._progress, this._rules);

  /// Null when the `sourates` pack is not installed.
  Future<ChallengeOverview?> call() async {
    final catalog = await _facts.catalog();
    if (catalog == null) return null;
    return ChallengeOverview(
      records: {
        for (final mode in ChallengeMode.values)
          if (await record(mode) case final best when best > 0) mode: best,
      },
      rules: await _rules.rules(),
      names: catalog.names,
    );
  }

  /// The best score of [mode]; 0 when it was never scored.
  Future<int> record(ChallengeMode mode) =>
      _progress.bestScore(QuizSessionKind.challenge, mode.id);
}

/// Draws a challenge. It has no known length: its questions are frozen by
/// batches of [batchSize], the next one added by
/// [RecordChallengeAnswerUseCase].
class StartChallengeUseCase {
  static const int batchSize = 30;

  /// Questions of level 1 at the start.
  static const int easyQuestions = 10;

  final RecitsRepository _recits;
  final SurahFactsRepository _facts;
  final QuizRulesRepository _rules;
  final QuizProgressRepository _progress;
  final QuizClock _clock;
  final Random _random;
  final Uuid _uuid;

  StartChallengeUseCase(
    this._recits,
    this._facts,
    this._rules,
    this._progress,
    this._clock, {
    Random? random,
    Uuid uuid = const Uuid(),
  }) : _random = random ?? Random(),
       _uuid = uuid;

  Future<QuizSession> call({
    required ChallengeMode mode,
    required QuestionTheme theme,
    required bool timer,
  }) async {
    // A challenge is never resumed.
    await FinishChallengeUseCase(_progress).open();
    final pool = await _pool();
    final rules = await _rules.rules();
    final lastRef = await _progress.lastPlayedRef(QuizSessionKind.challenge);
    final last = lastRef == null
        ? null
        : await _progress.latestSession(QuizSessionKind.challenge, lastRef);
    final items = [
      for (final question in pool.draw(
        theme: theme,
        count: batchSize,
        easyFirst: easyQuestions,
        last: {
          for (final answer in last?.answers ?? const <RecordedAnswer>[])
            last!.items[answer.itemIndex].knowledgeKey,
        },
        random: _random,
      ))
        question.build(_random),
    ];
    final collection = await LoadCollectionUseCase(_facts, _progress)();
    final now = _clock.nowUtc();
    return _progress.createSession(
      QuizSession(
        id: _uuid.v4(),
        kind: QuizSessionKind.challenge,
        ref: mode.id,
        contentVersion: (await _recits.catalog()).contentVersion,
        rules: ProgressRules.from(rules),
        params: QuizGameParams.challenge(
          mode == ChallengeMode.flawless ? 1 : rules.challengeLives,
        ),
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
          'theme': theme.id,
          if (timer) 'timer_s': rules.challengeTimerSeconds,
          'record': await _progress.bestScore(
            QuizSessionKind.challenge,
            mode.id,
          ),
          'completed': [
            for (final surah in collection?.surahs ?? const <CollectedSurah>[])
              if (surah.completed) surah.surah,
          ],
        },
      ),
    );
  }

  Future<QuestionPool> _pool() async => QuestionPool.of(
    await _recits.catalog(),
    await _facts.catalog() ?? (throw StateError('No sourates pack')),
  );

  /// The next batch of [session]; empty once every question was drawn.
  Future<List<QuizItem>> nextBatch(QuizSession session) async => [
    for (final question in (await _pool()).draw(
      theme: ChallengeGame.of(session).theme,
      count: batchSize,
      exclude: {for (final item in session.items) item.knowledgeKey},
      random: _random,
    ))
      question.build(_random),
  ];
}

/// Records an answer, and adds questions before they run out.
class RecordChallengeAnswerUseCase extends RecordAnswerUseCase {
  /// Questions left when the next batch is added.
  static const int margin = 5;

  final QuizProgressRepository _progress;
  final StartChallengeUseCase _start;

  RecordChallengeAnswerUseCase(this._progress, QuizClock clock, this._start)
    : super(_progress, clock);

  @override
  Future<RecordAnswerResult> call({
    required String sessionId,
    required QueueEntry entry,
    required int? chosenIndex,
    int? durationMs,
  }) async {
    final result = await super.call(
      sessionId: sessionId,
      entry: entry,
      chosenIndex: chosenIndex,
      durationMs: durationMs,
    );
    final session = result.session;
    if (session.status != QuizSessionStatus.inProgress ||
        session.queue.length - session.position > margin) {
      return result;
    }
    try {
      final longer = await _progress.appendItems(
        session.id,
        await _start.nextBatch(session),
      );
      return RecordAnswerResult(
        outcome: result.outcome,
        alreadyRecorded: result.alreadyRecorded,
        session: longer ?? session,
        card: result.card,
      );
    } catch (e) {
      // The answer is kept; the next one tries again.
      log('Challenge: no more questions added — $e');
      return result;
    }
  }
}

/// Ends a challenge before its last life, with its score.
class FinishChallengeUseCase {
  final QuizProgressRepository _progress;

  FinishChallengeUseCase(this._progress);

  Future<QuizSession?> call(String sessionId) =>
      _progress.finishEarly(sessionId);

  /// Ends the challenge left open by an app closed during it. Never while
  /// one is on screen.
  Future<void> open() async {
    for (final session in await _progress.inProgressSessions(
      QuizSessionKind.challenge,
    )) {
      await _progress.finishEarly(session.id);
    }
  }
}
