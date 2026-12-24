import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import '../../domain/entities/free_reading_day.dart';
import '../../domain/entities/reading_goal.dart';
import '../../domain/entities/reading_session.dart';
import 'local_date.dart';

/// Pages validated in one goal, for the per-goal breakdown.
class GoalPagesStat extends Equatable {
  final ReadingGoal goal;
  final int validatedCount;

  const GoalPagesStat({required this.goal, required this.validatedCount});

  double get fraction =>
      goal.totalPages == 0 ? 0 : validatedCount / goal.totalPages;

  @override
  List<Object?> get props => [goal, validatedCount];
}

/// Pages read on one day, and how many of them without a goal.
typedef DayPages = ({LocalDate day, int pages, int free});

/// Figures shown on the performance page: every goal, and free reading.
class ReadingStats extends Equatable {
  /// Pages read, in the goals or freely. A page read in two goals counts in
  /// each; read freely, it counts once a day, and not at all on a day when a
  /// goal already counts it.
  final int totalPages;

  /// Those of [totalPages] read without a goal.
  final int freePages;
  final int completedKhatmCount;

  /// Consecutive days with at least one page read, ending today or
  /// yesterday.
  final int currentStreak;
  final int bestStreak;
  final double averagePerDayLast30;
  final LocalDate? bestDay;
  final int bestDayPages;
  final Duration activeReadingTime;

  /// Pages read per local day, goals and free reading summed.
  final Map<LocalDate, int> pagesPerDay;

  /// Those of [pagesPerDay] read without a goal.
  final Map<LocalDate, int> freePagesPerDay;
  final List<GoalPagesStat> perGoal;
  final List<ReadingGoal> completedGoals;

  const ReadingStats({
    required this.totalPages,
    required this.freePages,
    required this.completedKhatmCount,
    required this.currentStreak,
    required this.bestStreak,
    required this.averagePerDayLast30,
    required this.bestDay,
    required this.bestDayPages,
    required this.activeReadingTime,
    required this.pagesPerDay,
    required this.freePagesPerDay,
    required this.perGoal,
    required this.completedGoals,
  });

  bool get isEmpty => totalPages == 0;

  DayPages on(LocalDate day) =>
      (day: day, pages: pagesPerDay[day] ?? 0, free: freePagesPerDay[day] ?? 0);

  /// Pages per day for the last [days] days ending [today], oldest first,
  /// with zeros for silent days.
  List<DayPages> lastDays(LocalDate today, int days) => [
    for (var i = days - 1; i >= 0; i--) on(today.addDays(-i)),
  ];

  @override
  List<Object?> get props => [
    totalPages,
    freePages,
    completedKhatmCount,
    currentStreak,
    bestStreak,
    averagePerDayLast30,
    bestDay,
    bestDayPages,
    activeReadingTime,
    pagesPerDay,
    freePagesPerDay,
    perGoal,
    completedGoals,
  ];
}

class ReadingStatsCalculator {
  const ReadingStatsCalculator._();

  static ReadingStats compute({
    required List<ReadingGoal> goals,
    required Map<String, Map<int, DateTime>> validatedByGoal,
    required List<ReadingSession> sessions,
    List<FreeReadingDay> freeReading = const [],
    required LocalDate today,
  }) {
    final pagesPerDay = <LocalDate, int>{};
    final goalPagesOfDay = <LocalDate, Set<int>>{};
    var total = 0;
    final perGoal = <GoalPagesStat>[];
    for (final goal in goals) {
      final validated = validatedByGoal[goal.id] ?? const {};
      total += validated.length;
      perGoal.add(GoalPagesStat(goal: goal, validatedCount: validated.length));
      for (final MapEntry(key: page, value: timestamp) in validated.entries) {
        final day = LocalDate.fromDateTime(timestamp);
        pagesPerDay[day] = (pagesPerDay[day] ?? 0) + 1;
        (goalPagesOfDay[day] ??= {}).add(page);
      }
    }
    final freePagesPerDay = <LocalDate, int>{};
    for (final free in freeReading) {
      final counted = goalPagesOfDay[free.day] ?? const {};
      final pages = free.pages.where((page) => !counted.contains(page)).length;
      if (pages > 0) {
        freePagesPerDay[free.day] = pages;
        pagesPerDay[free.day] = (pagesPerDay[free.day] ?? 0) + pages;
      }
    }
    final freePages = freePagesPerDay.values.fold(0, (a, b) => a + b);
    perGoal.sort((a, b) => b.validatedCount.compareTo(a.validatedCount));

    final completedGoals =
        goals
            .where((goal) => goal.status == ReadingGoalStatus.completed)
            .toList()
          ..sort((a, b) {
            final aDate = a.completedAt ?? a.updatedAt;
            final bDate = b.completedAt ?? b.updatedAt;
            return bDate.compareTo(aDate);
          });

    LocalDate? bestDay;
    var bestDayPages = 0;
    for (final entry in pagesPerDay.entries) {
      if (entry.value > bestDayPages ||
          (entry.value == bestDayPages &&
              bestDay != null &&
              entry.key.isAfter(bestDay))) {
        bestDay = entry.key;
        bestDayPages = entry.value;
      }
    }

    var last30 = 0;
    for (var i = 0; i < 30; i++) {
      last30 += pagesPerDay[today.addDays(-i)] ?? 0;
    }

    var activeTime = Duration.zero;
    for (final session in sessions) {
      activeTime += session.activeDuration;
    }
    for (final free in freeReading) {
      activeTime += free.active;
    }

    return ReadingStats(
      totalPages: total + freePages,
      freePages: freePages,
      completedKhatmCount: completedGoals.length,
      currentStreak: _currentStreak(pagesPerDay, today),
      bestStreak: _bestStreak(pagesPerDay),
      averagePerDayLast30: last30 / 30,
      bestDay: bestDay,
      bestDayPages: bestDayPages,
      activeReadingTime: activeTime,
      pagesPerDay: pagesPerDay,
      freePagesPerDay: freePagesPerDay,
      perGoal: perGoal,
      completedGoals: completedGoals,
    );
  }

  /// Days read in a row up to today; a day without reading yet today does
  /// not break a streak that ran until yesterday.
  static int _currentStreak(Map<LocalDate, int> pagesPerDay, LocalDate today) {
    var day = (pagesPerDay[today] ?? 0) > 0 ? today : today.addDays(-1);
    var streak = 0;
    while ((pagesPerDay[day] ?? 0) > 0) {
      streak++;
      day = day.addDays(-1);
    }
    return streak;
  }

  static int _bestStreak(Map<LocalDate, int> pagesPerDay) {
    final days =
        pagesPerDay.entries
            .where((entry) => entry.value > 0)
            .map((entry) => entry.key)
            .toList()
          ..sort();
    var best = 0;
    var run = 0;
    LocalDate? previous;
    for (final day in days) {
      run = previous != null && previous.daysUntil(day) == 1 ? run + 1 : 1;
      best = math.max(best, run);
      previous = day;
    }
    return best;
  }
}
