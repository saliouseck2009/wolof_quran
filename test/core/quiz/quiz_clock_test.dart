import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/quiz/quiz_clock.dart';
import 'package:wolof_quran/core/reading/local_date.dart';

/// A clock whose time the test sets.
class _MutableClock {
  DateTime time;
  _MutableClock(this.time);
  Clock get clock => Clock(() => time);
}

void main() {
  group('day of an answer', () {
    test('changes exactly at local midnight', () {
      final fake = _MutableClock(DateTime(2026, 12, 14, 23, 59, 59, 999));
      final quizClock = QuizClock(clock: fake.clock);

      expect(quizClock.today(), const LocalDate(2026, 12, 14));

      fake.time = DateTime(2026, 12, 15);
      expect(quizClock.today(), const LocalDate(2026, 12, 15));
    });

    test('a round that crosses midnight counts each answer on its day', () {
      final fake = _MutableClock(DateTime(2026, 12, 14, 23, 58));
      final quizClock = QuizClock(clock: fake.clock);

      final firstAnswer = quizClock.today();
      fake.time = fake.time.add(const Duration(minutes: 3));
      final secondAnswer = quizClock.today();

      expect(firstAnswer, const LocalDate(2026, 12, 14));
      expect(secondAnswer, const LocalDate(2026, 12, 15));
      expect(firstAnswer.daysUntil(secondAnswer), 1);
    });

    test('tomorrow is one calendar day later, across month and year', () {
      final fake = _MutableClock(DateTime(2026, 12, 31, 18));
      final quizClock = QuizClock(clock: fake.clock);
      final today = quizClock.today();

      fake.time = DateTime(2027, 1, 1, 8);

      expect(quizClock.today(), today.addDays(1));
      expect(quizClock.today(), const LocalDate(2027, 1, 1));
    });

    test('follows the zone clock of package:clock by default', () {
      withClock(Clock.fixed(DateTime(2026, 3, 2, 10)), () {
        expect(QuizClock().today(), const LocalDate(2026, 3, 2));
      });
    });

    test('stored instants are UTC, the day is the local one', () {
      final local = DateTime(2026, 12, 15, 0, 30);
      final quizClock = QuizClock(clock: Clock.fixed(local));

      expect(quizClock.nowUtc().isUtc, isTrue);
      expect(quizClock.nowUtc(), local.toUtc());
      expect(quizClock.today(), LocalDate.fromDateTime(local));
    });
  });

  group('time zone', () {
    // Dart cannot change the time zone of a running test: the device zone
    // is read from the TZ environment variable at start. This group holds
    // in any zone; run it with TZ=Pacific/Kiritimati, TZ=Pacific/Pago_Pago,
    // TZ=America/New_York (daylight saving) and TZ=Africa/Dakar.

    test('the day of a UTC instant is its day in the device zone', () {
      final instant = DateTime.utc(2026, 12, 15, 23, 30);
      final quizClock = QuizClock(clock: Clock.fixed(instant));
      final expected = instant.add(instant.toLocal().timeZoneOffset);

      expect(
        quizClock.today(),
        LocalDate(expected.year, expected.month, expected.day),
      );
    });

    test('a day already recorded never moves with the zone', () {
      // Answers store their LocalDate as YYYY-MM-DD at answer time; it is
      // read back as is, never recomputed from the UTC instant.
      final recorded = QuizClock(
        clock: Clock.fixed(DateTime(2026, 12, 15, 23, 50)),
      ).today().toIso();

      expect(LocalDate.parse(recorded), const LocalDate(2026, 12, 15));
    });

    test('debug days keep the wall-clock time across daylight saving', () {
      // Every day of a year, near both ends of the day: one more debug day
      // is always exactly the next calendar day.
      for (var day = 0; day < 366; day++) {
        for (final hour in [0, 23]) {
          final start = DateTime(2026, 1, 1 + day, hour, 30);
          final quizClock = QuizClock(clock: Clock.fixed(start));
          final today = quizClock.today();

          quizClock.advanceDebugDays();

          expect(quizClock.today(), today.addDays(1), reason: '$start');
          expect(quizClock.now().hour, start.hour, reason: '$start');
        }
      }
    });
  });

  group('debug days', () {
    test('advance and reset', () {
      final quizClock = QuizClock(
        clock: Clock.fixed(DateTime(2026, 12, 14, 9)),
      );

      quizClock.advanceDebugDays();
      expect(quizClock.today(), const LocalDate(2026, 12, 15));
      quizClock.advanceDebugDays(3);
      expect(quizClock.today(), const LocalDate(2026, 12, 18));
      expect(quizClock.debugDays, 4);

      quizClock.resetDebugDays();
      expect(quizClock.today(), const LocalDate(2026, 12, 14));
    });
  });
}
