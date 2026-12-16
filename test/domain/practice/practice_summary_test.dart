import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/domain/entities/practice/practice_summary.dart';

// Wednesday 16 December 2026; the week runs from Monday 14 to Sunday 20.
const _today = LocalDate(2026, 12, 16);

LocalDate _d(int day) => LocalDate(2026, 12, day);

PracticeSummary _summary(Set<int> days, {int grace = 1, LocalDate? today}) =>
    PracticeSummary.compute(
      practiced: {for (final day in days) _d(day)},
      today: today ?? _today,
      gracePerWeek: grace,
    );

const _done = PracticeDayStatus.done;
const _grace = PracticeDayStatus.grace;
const _missed = PracticeDayStatus.missed;
const _todayS = PracticeDayStatus.today;
const _up = PracticeDayStatus.upcoming;

void main() {
  test('no practice: nothing', () {
    final summary = _summary({});
    expect(summary.currentStreak, 0);
    expect(summary.bestStreak, 0);
    expect(summary.week, [_missed, _missed, _todayS, _up, _up, _up, _up]);
  });

  test('days in a row up to today', () {
    final summary = _summary({14, 15, 16});
    expect(summary.currentStreak, 3);
    expect(summary.todayDone, isTrue);
    expect(summary.week, [_done, _done, _done, _up, _up, _up, _up]);
  });

  test('today without practice does not break the streak yet', () {
    final summary = _summary({13, 14, 15});
    expect(summary.currentStreak, 3);
    expect(summary.todayDone, isFalse);
    expect(summary.week[2], _todayS);
  });

  test('one missed day in the week: the grace day keeps the streak', () {
    // Sunday 13, Monday 14 missed, Tuesday 15, today.
    final summary = _summary({13, 15, 16});
    expect(summary.currentStreak, 3, reason: 'the grace day adds nothing');
    expect(summary.week, [_grace, _done, _done, _up, _up, _up, _up]);
  });

  test('two missed days in the same week break it', () {
    // Monday 14 and Tuesday 15 missed.
    final summary = _summary({12, 13, 16});
    expect(summary.currentStreak, 1);
    expect(summary.bestStreak, 2);
    expect(summary.week, [_missed, _missed, _done, _up, _up, _up, _up]);
  });

  test('a grace day per week: two weeks, two missed days', () {
    // Friday 11 missed (week of the 7th), Tuesday 15 missed (this week).
    final summary = _summary({9, 10, 12, 13, 14, 16});
    expect(summary.currentStreak, 6);
  });

  test('without grace a missed day breaks the streak', () {
    expect(_summary({13, 15, 16}, grace: 0).currentStreak, 2);
  });

  test('a grace day before the very first practice is not used', () {
    // Practised only yesterday; Monday is before it.
    final summary = _summary({15});
    expect(summary.currentStreak, 1);
    expect(summary.week, [_missed, _done, _todayS, _up, _up, _up, _up]);
  });

  test('yesterday missed, today not done yet: still alive with grace', () {
    final summary = _summary({13, 14});
    expect(summary.currentStreak, 2);
    expect(summary.week, [_done, _grace, _todayS, _up, _up, _up, _up]);
  });

  test('the record is the longest streak ever', () {
    final summary = _summary({1, 2, 3, 4, 5, 6, 10, 15, 16});
    expect(summary.bestStreak, 6);
    expect(summary.currentStreak, 2);
    expect(summary.totalDays, 9);
  });

  test('a new week starts on Monday', () {
    final monday = _summary({14}, today: _d(14));
    expect(monday.week, [_done, _up, _up, _up, _up, _up, _up]);
    final sunday = _summary({20}, today: _d(20));
    expect(sunday.week.last, _done);
  });
}
