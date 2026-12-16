import 'package:equatable/equatable.dart';

import '../../../core/reading/local_date.dart';

/// State of a day in the week line of the quiz home.
enum PracticeDayStatus {
  /// A page read or a quiz question answered.
  done,

  /// Missed, filled by the grace day of its week: the streak holds.
  grace,

  /// Missed and not filled.
  missed,

  /// Today, nothing done yet.
  today,

  /// Later this week.
  upcoming,
}

/// The practice days of the user: current streak, record and this week.
class PracticeSummary extends Equatable {
  /// Practice days in a row up to today; grace days keep it without
  /// adding to it. Today without practice does not break it yet.
  final int currentStreak;

  /// Longest streak ever, counted the same way.
  final int bestStreak;

  /// Every day with practice.
  final int totalDays;

  /// Monday to Sunday of the current week.
  final List<PracticeDayStatus> week;

  /// Whether today already counts.
  final bool todayDone;

  const PracticeSummary({
    required this.currentStreak,
    required this.bestStreak,
    required this.totalDays,
    required this.week,
    required this.todayDone,
  });

  /// The days in a row and the grace days of the week, from the days with
  /// practice. [gracePerWeek] missed days per calendar week (Monday to
  /// Sunday) are filled automatically.
  factory PracticeSummary.compute({
    required Set<LocalDate> practiced,
    required LocalDate today,
    required int gracePerWeek,
  }) {
    final current = _streakEndingAt(today, practiced, gracePerWeek);
    var best = current.count;
    for (final day in practiced) {
      if (day.isAfter(today)) continue;
      final streak = _streakEndingAt(day, practiced, gracePerWeek).count;
      if (streak > best) best = streak;
    }
    final monday = today.addDays(-(today.toDateTime().weekday - 1));
    final week = [
      for (var i = 0; i < 7; i++)
        _status(monday.addDays(i), today, practiced, current.graceDays),
    ];
    return PracticeSummary(
      currentStreak: current.count,
      bestStreak: best,
      totalDays: practiced.where((d) => !d.isAfter(today)).length,
      week: week,
      todayDone: practiced.contains(today),
    );
  }

  static PracticeDayStatus _status(
    LocalDate day,
    LocalDate today,
    Set<LocalDate> practiced,
    Set<LocalDate> graceDays,
  ) {
    if (day.isAfter(today)) return PracticeDayStatus.upcoming;
    if (practiced.contains(day)) return PracticeDayStatus.done;
    if (day == today) return PracticeDayStatus.today;
    if (graceDays.contains(day)) return PracticeDayStatus.grace;
    return PracticeDayStatus.missed;
  }

  /// Walks back from [end]: [end] itself without practice does not break
  /// the streak; a missed day is filled while its week has grace left; a
  /// grace day only counts when practice comes before it.
  static ({int count, Set<LocalDate> graceDays}) _streakEndingAt(
    LocalDate end,
    Set<LocalDate> practiced,
    int gracePerWeek,
  ) {
    if (practiced.isEmpty) return (count: 0, graceDays: const {});
    final earliest = practiced.reduce((a, b) => a.isBefore(b) ? a : b);
    var count = 0;
    final committed = <LocalDate>{};
    final pending = <LocalDate>[];
    final usedByWeek = <LocalDate, int>{};
    LocalDate weekOf(LocalDate d) => d.addDays(-(d.toDateTime().weekday - 1));

    var day = end;
    if (practiced.contains(day)) count++;
    day = day.addDays(-1);
    while (!day.isBefore(earliest)) {
      if (practiced.contains(day)) {
        count++;
        committed.addAll(pending);
        pending.clear();
      } else {
        final week = weekOf(day);
        final used = usedByWeek[week] ?? 0;
        if (used >= gracePerWeek) break;
        usedByWeek[week] = used + 1;
        pending.add(day);
      }
      day = day.addDays(-1);
    }
    return (count: count, graceDays: committed);
  }

  @override
  List<Object?> get props => [
    currentStreak,
    bestStreak,
    totalDays,
    week,
    todayDone,
  ];
}
