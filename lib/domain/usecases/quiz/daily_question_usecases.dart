import 'dart:math' show Random;

import 'package:uuid/uuid.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../../core/reading/local_date.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/progress/knowledge_key.dart';
import '../../entities/quiz/progress/progress_rules.dart';
import '../../entities/quiz/quiz_features.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/recits_repository.dart';
import 'quiz_game_usecases.dart';

/// Chooses the question of a day, once, so the home, the notification and
/// the screen show the same one all day.
///
/// The rule (gap 3 of the design file, decision Q1: stories only in
/// 1.5.0): a question of variant 1 whose fact was never answered in any
/// game nor picked for another day, from the first story in the order of
/// the prophets that is not finished yet; when every fact was answered,
/// the one answered longest ago. A pick whose question was withdrawn is
/// chosen again while that day's question is not played.
class PickDailyQuestionUseCase {
  final RecitsRepository _recits;
  final QuizProgressRepository _progress;

  PickDailyQuestionUseCase(this._recits, this._progress);

  Future<DailyPick> call(LocalDate date) async {
    final catalog = await _recits.catalog();
    final existing = await _progress.dailyPick(date);
    if (existing != null) {
      if (catalog.question(existing.questionId) != null) return existing;
      final session = await _progress.latestSession(
        QuizSessionKind.dailyQuestion,
        date.toIso(),
      );
      if (session != null && session.answers.isNotEmpty) return existing;
      await _progress.deleteDailyPick(date);
    }
    final question = await _choose(catalog, date);
    return _progress.saveDailyPick(
      DailyPick(
        date: date,
        questionId: question.id,
        knowledgeKey: KnowledgeKey.recit(question.factId),
      ),
    );
  }

  Future<RecitQuestion> _choose(RecitsCatalog catalog, LocalDate date) async {
    final answered = await _progress.answeredKnowledgeKeys();
    // Picks of the last weeks and of the days ahead are not repeated.
    final picked = {
      for (final pick in await _progress.dailyPicksFrom(date.addDays(-60)))
        if (pick.date != date) pick.knowledgeKey.value,
    };
    final results = await _progress.mancheResults();
    final candidates = [
      for (final q in catalog.questions)
        if (q.variant == 1) q,
    ];
    if (candidates.isEmpty) throw StateError('No question of the day');
    String keyOf(RecitQuestion q) => KnowledgeKey.recit(q.factId).value;

    for (final recit in catalog.recits) {
      final finished = recit.mancheIds.every(results.containsKey);
      if (finished) continue;
      for (final q in candidates) {
        if (q.character == recit.character &&
            !answered.contains(keyOf(q)) &&
            !picked.contains(keyOf(q))) {
          return q;
        }
      }
    }
    for (final q in candidates) {
      if (!answered.contains(keyOf(q)) && !picked.contains(keyOf(q))) {
        return q;
      }
    }
    // Everything answered: the fact answered longest ago.
    final last = await _progress.lastAnswerByKnowledge();
    final pool = candidates.where((q) => !picked.contains(keyOf(q))).toList();
    final from = pool.isEmpty ? candidates : pool;
    return from.reduce(
      (a, b) => (last[keyOf(a)] ?? 0) <= (last[keyOf(b)] ?? 0) ? a : b,
    );
  }
}

/// The game of the question of a day: the one already played (to read
/// again), the one left open, or a new one with the day's pick. A game
/// left open whose question was withdrawn since gives way to a new one.
class StartDailyQuestionUseCase {
  final RecitsRepository _recits;
  final QuizRulesRepository _rules;
  final QuizProgressRepository _progress;
  final QuizClock _clock;
  final PickDailyQuestionUseCase _pick;
  final Random _random;
  final Uuid _uuid;

  StartDailyQuestionUseCase(
    this._recits,
    this._rules,
    this._progress,
    this._clock, {
    Random? random,
    Uuid uuid = const Uuid(),
  }) : _pick = PickDailyQuestionUseCase(_recits, _progress),
       _random = random ?? Random(),
       _uuid = uuid;

  Future<QuizSession> call() async {
    final today = _clock.today();
    final ref = today.toIso();
    final existing = await _progress.latestSession(
      QuizSessionKind.dailyQuestion,
      ref,
    );
    if (existing != null && existing.answers.isNotEmpty) return existing;
    final catalog = await _recits.catalog();
    if (existing != null) {
      if (catalog.question(existing.items.single.questionId) != null) {
        return existing;
      }
      // Ends it: only one game of the day can be in progress.
      await dropWithdrawnItems(existing, catalog, _progress);
    }

    final pick = await _pick(today);
    final question = catalog.question(pick.questionId);
    if (question == null) {
      throw StateError('Unknown question ${pick.questionId}');
    }
    final manche = mancheOf(catalog, question);
    final now = _clock.nowUtc();
    return _progress.createSession(
      QuizSession(
        id: _uuid.v4(),
        kind: QuizSessionKind.dailyQuestion,
        ref: ref,
        contentVersion: catalog.contentVersion,
        rules: ProgressRules.from(await _rules.rules()),
        params: QuizGameParams.dailyQuestion,
        items: [
          recitItem(
            question,
            random: _random,
            recitId: manche == null ? '' : recitIdOf(catalog, manche.id),
            mancheId: manche?.id ?? '',
          ),
        ],
        queue: const [QueueEntry(0)],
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
}

/// Where the user stands with today's question.
enum DailyQuestionStatus {
  /// Switched off in the rules.
  unavailable,

  /// Not answered yet.
  waiting,

  /// Answered today.
  done,
}

/// Tells the app home about today's question. It never picks the question,
/// so it also works before the quiz content is installed.
class LoadDailyQuestionStatusUseCase {
  final QuizRulesRepository _rules;
  final QuizProgressRepository _progress;
  final QuizClock _clock;

  LoadDailyQuestionStatusUseCase(this._rules, this._progress, this._clock);

  Future<DailyQuestionStatus> call() async {
    final features = QuizFeatures(await _rules.rules());
    if (!features.isAvailable(QuizFeature.dailyQuestion)) {
      return DailyQuestionStatus.unavailable;
    }
    final session = await _progress.latestSession(
      QuizSessionKind.dailyQuestion,
      _clock.today().toIso(),
    );
    return session != null && session.answers.isNotEmpty
        ? DailyQuestionStatus.done
        : DailyQuestionStatus.waiting;
  }
}
