// Acceptance tests of Mes performances (BRIEF-PHASE-6.md, section 8), on
// the real content. Make them pass by fixing the code, never by weakening
// one.
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:wolof_quran/domain/entities/practice/practice_calendar.dart';
import 'package:wolof_quran/domain/entities/practice/practice_summary.dart';

import '../../support/quiz/performance_seed.dart';
import '../../support/quiz/quiz_game_harness.dart';

void main() {
  group('calendar', () {
    PracticeCalendar calendar(
      Map<LocalDate, PracticeKind> days, {
      LocalDate today = const LocalDate(2026, 12, 16),
      int grace = 1,
    }) =>
        PracticeCalendar.compute(days: days, today: today, gracePerWeek: grace);
    LocalDate dec(int day) => LocalDate(2026, 12, day);

    test('the three states, a missed day and the days to come', () {
      final month = calendar({
        dec(8): PracticeKind.reading,
        dec(9): PracticeKind.quiz,
        dec(10): PracticeKind.both,
      }).month(2026, 12);
      CalendarDayState state(int day) => month.days[day - 1].state;
      expect(state(7), CalendarDayState.none);
      expect(state(8), CalendarDayState.reading);
      expect(state(9), CalendarDayState.quiz);
      expect(state(10), CalendarDayState.both);
      expect(state(11), CalendarDayState.none);
      expect(state(16), CalendarDayState.none, reason: 'today, nothing yet');
      expect(state(17), CalendarDayState.upcoming);
      expect(month.days, hasLength(31));
    });

    test('one grace day a week, at most', () {
      // Week of Monday 7: 8, 10, 11 and 13 missed. The latest one, next to
      // the current streak, takes the grace day.
      final month = calendar({
        for (final day in [7, 9, 12, 14, 15]) dec(day): PracticeKind.quiz,
      }).month(2026, 12);
      expect(
        [
          for (final day in month.days)
            if (day.state == CalendarDayState.grace) day.date,
        ],
        [dec(13)],
      );
    });

    test('an old streak keeps its grace days', () {
      // Two missed days break it on 17 and 18 November; 11 is filled.
      final month = calendar({
        for (final day in [9, 10, 12, 13, 14, 15, 16])
          LocalDate(2026, 11, day): PracticeKind.reading,
        dec(15): PracticeKind.quiz,
      }).month(2026, 11);
      expect(
        [
          for (final day in month.days)
            if (day.state == CalendarDayState.grace) day.date,
        ],
        [const LocalDate(2026, 11, 11)],
      );
    });

    test('the grace days are those of the streak', () {
      final practiced = {
        for (final day in [7, 8, 10, 11, 12, 13, 15]) dec(day),
      };
      final summary = PracticeSummary.compute(
        practiced: practiced,
        today: dec(16),
        gracePerWeek: 1,
      );
      expect(summary.currentStreak, 7);
      expect(summary.graceDays, {dec(9), dec(14)});
      final month = calendar({
        for (final day in practiced) day: PracticeKind.reading,
      }).month(2026, 12);
      expect({
        for (final day in month.days)
          if (day.state == CalendarDayState.grace) day.date,
      }, summary.graceDays);
    });

    test('a month starting on a Sunday has six empty cells before it', () {
      // 1 November 2026 is a Sunday.
      final month = calendar({
        const LocalDate(2026, 11, 1): PracticeKind.quiz,
      }).month(2026, 11);
      expect(month.leadingBlanks, 6);
      expect(month.days, hasLength(30));
      expect(month.days.first.state, CalendarDayState.quiz);
      // 1 June 2026 is a Monday.
      expect(calendar({}).month(2026, 6).leadingBlanks, 0);
    });

    test('29 February', () {
      final leap = calendar({
        const LocalDate(2028, 2, 28): PracticeKind.quiz,
        const LocalDate(2028, 2, 29): PracticeKind.reading,
        const LocalDate(2028, 3, 1): PracticeKind.quiz,
      }, today: const LocalDate(2028, 3, 1));
      final month = leap.month(2028, 2);
      expect(month.days, hasLength(29));
      expect(month.days.last.state, CalendarDayState.reading);
      expect(calendar({}).month(2027, 2).days, hasLength(28));
    });

    test('from the month of the first day to the current one', () {
      final days = {const LocalDate(2026, 10, 31): PracticeKind.quiz};
      expect(calendar(days).firstMonth, const LocalDate(2026, 10, 1));
      expect(calendar({}).firstMonth, const LocalDate(2026, 12, 1));
    });
  });

  group('days and figures', () {
    late QuizGameHarness h;

    setUp(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates'],
        enabledGames: {'collection', 'defi', 'duel'},
      );
    });
    tearDown(() => h.dispose());

    Future<CalendarDayState> today() async {
      final calendar = await h.performance.calendar();
      final day = h.clock.today();
      return calendar.month(day.year, day.month).days[day.day - 1].state;
    }

    test('nothing yet: an empty page, no percentage', () async {
      final performance = await h.performance.load();
      expect(performance.isEmpty, isTrue);
      expect(performance.total.questions, 0);
      expect(performance.total.alonePercent, isNull);
      expect(performance.weekStory, isNull);
      expect(performance.medalCount, 18);
    });

    test('a day with only reading', () async {
      await h.readPage();
      expect(await today(), CalendarDayState.reading);
      final performance = await h.performance.load();
      expect(performance.isEmpty, isFalse);
      expect(performance.practice.currentStreak, 1);
      expect(performance.total.alonePercent, isNull);
    });

    test('a day with only a quiz answer, then reading too', () async {
      await h.answer(await h.startManche('m-musa-1'), correct: true);
      expect(await today(), CalendarDayState.quiz);
      await h.readPage();
      expect(await today(), CalendarDayState.both);
    });

    test('a duel alone counts as quiz, and nothing else', () async {
      await h.saveDuel(won: true);
      expect(await today(), CalendarDayState.quiz);
      final performance = await h.performance.load();
      expect(performance.isEmpty, isFalse);
      expect(performance.total.questions, 0);
      expect(performance.duelsWon, 1);
    });

    test('a duel lost or drawn is not won', () async {
      await h.saveDuel(won: false);
      await h.seedDuel(scores: (30, 30));
      expect((await h.performance.load()).duelsWon, 0);
    });

    test('first answers in game; the hint, the retry and the revision '
        'are not « du premier coup »', () async {
      var session = await h.startManche('m-musa-1');
      session = (await h.answer(session, correct: false)).session;
      while (!session.isCompleted) {
        session = (await h.answer(session, correct: true)).session;
      }
      final count = session.items.length;
      var performance = await h.performance.load();
      expect(performance.week.questions, count);
      expect(performance.week.alone, count - 1);
      expect(performance.week.recovered, 0);
      expect(
        performance.total.alonePercent,
        ((count - 1) * 100 / count).round(),
      );
      expect(performance.weekStory?.recit.id, 'musa');
      expect(performance.weekStory?.count, 1);

      h.nextDay();
      final revision = (await h.startRevision())!;
      await h.answer(revision, correct: true);
      performance = await h.performance.load();
      expect(performance.week.questions, count, reason: 'not the revision');
      expect(performance.week.recovered, 1);
    });

    test('the week starts on Monday', () async {
      await h.answer(await h.startManche('m-musa-1'), correct: true);
      h.nextDay(7);
      final performance = await h.performance.load();
      expect(performance.weekStart, const LocalDate(2026, 12, 21));
      expect(performance.week.questions, 0);
      expect(performance.total.questions, 1);
    });

    test('questions per day, zeros included, up to today', () async {
      await h.seedAnswers(const LocalDate(2026, 12, 13), 3);
      await h.seedAnswers(const LocalDate(2026, 12, 14), 2);
      await h.seedAnswers(const LocalDate(2026, 12, 14), 4, game: 'revision');
      final days = await h.performance.questionsPerDay(7);
      expect(days, hasLength(7));
      expect(days.first.$1, const LocalDate(2026, 12, 8));
      expect([for (final day in days) day.$2], [0, 0, 0, 0, 0, 3, 2]);
    });

    test('the reset empties the figures, never the days nor the reminder '
        'settings', () async {
      await h.readPage();
      await h.answer(await h.startManche('m-musa-1'), correct: true);
      await h.saveDuel(won: true);
      h.settings.value = h.settings.value.copyWith(reminderEnabled: true);
      await h.services.resetQuiz();
      final performance = await h.performance.load();
      expect(performance.isEmpty, isFalse);
      expect(performance.total.questions, 0);
      expect(performance.duelsWon, 0);
      expect(performance.practice.currentStreak, 1);
      expect(await today(), CalendarDayState.both);
      expect(
        (await h.performance.questionsPerDay(7)).every((d) => d.$2 == 0),
        isTrue,
      );
      expect(h.settings.value.reminderEnabled, isTrue);
    });

    test('the page writes nothing but badges', () async {
      await h.readPage();
      await h.performance.load();
      await h.performance.calendar();
      for (final table in [
        QuizSchema.answers,
        QuizSchema.sessions,
        QuizSchema.duels,
      ]) {
        expect(await h.database.db.query(table), isEmpty, reason: table);
      }
    });
  });

  test('a game switched off hides its figures', () async {
    final h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates'],
    );
    addTearDown(h.dispose);
    await h.seedDuel(scores: (30, 10));
    final performance = await h.performance.load();
    expect(performance.duelsWon, isNull);
    expect(performance.challengeRecord, isNull);
    expect(performance.completedSurahs, isNull);
  });
}
