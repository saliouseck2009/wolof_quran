import '../../../core/quiz/quiz_clock.dart';
import '../../../core/reading/local_date.dart';
import '../../../core/reading/reading_stats_calculator.dart';
import '../../entities/practice/practice_calendar.dart';
import '../../entities/quiz/performance.dart';
import '../../entities/quiz/quiz_features.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/free_reading_repository.dart';
import '../../repositories/practice_activity_repository.dart';
import '../../repositories/quiz/performance_repository.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/recits_repository.dart';
import '../../repositories/reading_goal_repository.dart';
import '../practice_activity_usecases.dart';
import 'challenge_usecases.dart';
import 'collection_usecases.dart';

/// The figures of Mes performances.
class LoadPerformanceUseCase {
  final PerformanceRepository _performance;
  final LoadPracticeSummaryUseCase _practice;
  final RecitsRepository _recits;
  final QuizProgressRepository _progress;
  final LoadCollectionUseCase _collection;
  final QuizRulesRepository _rules;
  final QuizClock _clock;

  LoadPerformanceUseCase({
    required PerformanceRepository performance,
    required LoadPracticeSummaryUseCase practice,
    required RecitsRepository recits,
    required QuizProgressRepository progress,
    required LoadCollectionUseCase collection,
    required QuizRulesRepository rules,
    required QuizClock clock,
  }) : _performance = performance,
       _practice = practice,
       _recits = recits,
       _progress = progress,
       _collection = collection,
       _rules = rules,
       _clock = clock;

  Future<Performance> call() async {
    final today = _clock.today();
    final monday = today.addDays(-(today.toDateTime().weekday - 1));
    final features = QuizFeatures(await _rules.rules());
    final catalog = await _recits.catalog();
    final results = await _progress.mancheResults();
    return Performance(
      practice: await _practice(),
      weekStart: monday,
      week: await _performance.figures(from: monday),
      total: await _performance.figures(),
      weekStory: _weekStory(
        catalog,
        await _performance.finishedManches(monday),
      ),
      masteredCards: await _performance.masteredCards(),
      medalsEarned: catalog.recits
          .where(
            (r) =>
                r.mancheIds.isNotEmpty &&
                r.mancheIds.every(results.containsKey),
          )
          .length,
      medalCount: catalog.recits.length,
      completedSurahs: features.isAvailable(QuizFeature.collection)
          ? (await _collection())?.completedCount
          : null,
      challengeRecord: features.isAvailable(QuizFeature.challenge)
          ? await _progress.bestScore(
              QuizSessionKind.challenge,
              ChallengeMode.lives.id,
            )
          : null,
      duelsWon: features.isAvailable(QuizFeature.duel)
          ? await _performance.duelsWon()
          : null,
    );
  }

  /// The story with the most rounds; the first of the stories on a tie.
  static ({Recit recit, int count})? _weekStory(
    RecitsCatalog catalog,
    Map<String, int> manches,
  ) {
    ({Recit recit, int count})? best;
    for (final recit in catalog.recits) {
      final count = recit.mancheIds.fold(0, (n, id) => n + (manches[id] ?? 0));
      if (count > (best?.count ?? 0)) best = (recit: recit, count: count);
    }
    return best;
  }
}

/// « Mon calendrier »: the days of practice since the first one.
class LoadPracticeCalendarUseCase {
  final PracticeActivityRepository _activity;
  final QuizRulesRepository _rules;
  final QuizClock _clock;

  LoadPracticeCalendarUseCase(this._activity, this._rules, this._clock);

  Future<PracticeCalendar> call() async => PracticeCalendar.compute(
    days: await _activity.practiceKinds(),
    today: _clock.today(),
    gracePerWeek: (await _rules.rules()).gracePerWeek,
  );
}

/// « Questions par jour »: the last days up to today, zeros included.
class LoadQuestionsPerDayUseCase {
  final PerformanceRepository _performance;
  final QuizClock _clock;

  LoadQuestionsPerDayUseCase(this._performance, this._clock);

  Future<List<(LocalDate, int)>> call(int days) async {
    final from = _clock.today().addDays(1 - days);
    final counts = await _performance.questionsPerDay(from);
    return [
      for (var i = 0; i < days; i++)
        (from.addDays(i), counts[from.addDays(i)] ?? 0),
    ];
  }
}

/// The figures of the reading, in the goals or not, as « Ma lecture » counts
/// them.
class LoadReadingFiguresUseCase {
  final ReadingGoalRepository _goals;
  final FreeReadingRepository _freeReading;
  final QuizClock _clock;

  LoadReadingFiguresUseCase(this._goals, this._freeReading, this._clock);

  Future<ReadingStats> call() async => ReadingStatsCalculator.compute(
    goals: await _goals.getGoals(),
    validatedByGoal: await _goals.getAllValidatedPages(),
    sessions: await _goals.getAllSessions(),
    freeReading: await _freeReading.days(),
    today: _clock.today(),
  );
}
