import 'package:equatable/equatable.dart';

import '../../../core/reading/local_date.dart';
import 'practice_summary.dart';

/// What was done on a day of practice. A duel counts as quiz.
enum PracticeKind { reading, quiz, both }

enum CalendarDayState {
  both,
  reading,
  quiz,

  /// Missed, filled by the grace day of its week.
  grace,

  /// Nothing done.
  none,

  /// After today.
  upcoming,
}

class CalendarDay extends Equatable {
  final LocalDate date;
  final CalendarDayState state;

  const CalendarDay(this.date, this.state);

  @override
  List<Object?> get props => [date, state];
}

class CalendarMonth extends Equatable {
  /// Empty cells before the first day; the weeks start on Monday.
  final int leadingBlanks;
  final List<CalendarDay> days;

  const CalendarMonth({required this.leadingBlanks, required this.days});

  @override
  List<Object?> get props => [leadingBlanks, days];
}

/// The days of practice, month by month. It starts with the first day
/// counted: the reading done before the quiz existed is not rebuilt, so the
/// calendar never contradicts the streak.
class PracticeCalendar extends Equatable {
  final Map<LocalDate, PracticeKind> days;
  final Set<LocalDate> graceDays;
  final LocalDate today;

  const PracticeCalendar._({
    required this.days,
    required this.graceDays,
    required this.today,
  });

  factory PracticeCalendar.compute({
    required Map<LocalDate, PracticeKind> days,
    required LocalDate today,
    required int gracePerWeek,
  }) => PracticeCalendar._(
    days: days,
    graceDays: PracticeSummary.allGraceDays(
      practiced: days.keys.toSet(),
      today: today,
      gracePerWeek: gracePerWeek,
    ),
    today: today,
  );

  /// First day of the month of the first day of practice, of this month
  /// without any.
  LocalDate get firstMonth {
    var first = today;
    for (final day in days.keys) {
      if (day.isBefore(first)) first = day;
    }
    return LocalDate(first.year, first.month, 1);
  }

  CalendarMonth month(int year, int month) {
    final first = LocalDate(year, month, 1);
    final next = month == 12
        ? LocalDate(year + 1, 1, 1)
        : LocalDate(year, month + 1, 1);
    return CalendarMonth(
      leadingBlanks: first.toDateTime().weekday - 1,
      days: [
        for (var i = 0; i < first.daysUntil(next); i++)
          CalendarDay(first.addDays(i), stateOf(first.addDays(i))),
      ],
    );
  }

  CalendarDayState stateOf(LocalDate day) {
    if (day.isAfter(today)) return CalendarDayState.upcoming;
    return switch (days[day]) {
      PracticeKind.both => CalendarDayState.both,
      PracticeKind.reading => CalendarDayState.reading,
      PracticeKind.quiz => CalendarDayState.quiz,
      null =>
        graceDays.contains(day)
            ? CalendarDayState.grace
            : CalendarDayState.none,
    };
  }

  @override
  List<Object?> get props => [days, graceDays, today];
}
