import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/datasources/daily_activity_local_data_source.dart';
import 'package:wolof_quran/data/repositories/practice_activity_repository_impl.dart';
import 'package:wolof_quran/domain/entities/practice/practice_summary.dart';
import 'package:wolof_quran/domain/usecases/practice_activity_usecases.dart';

import '../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness h;
  late PracticeActivityRepositoryImpl repository;

  setUp(() async {
    h = await QuizGameHarness.create();
    repository = PracticeActivityRepositoryImpl(
      DailyActivityLocalDataSource(() async => h.database.db),
    );
  });
  tearDown(() => h.dispose());

  test('a day with only reading counts', () async {
    await RecordReadingPageUseCase(repository, h.clock)();
    await RecordReadingPageUseCase(repository, h.clock)();

    expect(await repository.practicedDaysSince(const LocalDate(2026, 12, 1)), {
      const LocalDate(2026, 12, 14),
    });
    final row = await h.database.db.query('daily_activity');
    expect(row.single['reading_pages'], 2);
    expect(row.single['quiz_answers'], 0);
  });

  test('a day with only a duel counts', () async {
    await h.database.db.insert('daily_activity', {
      'local_date': '2026-12-14',
      'quiz_answers': 0,
      'reading_pages': 0,
      'duels': 1,
    });
    expect(await repository.practicedDaysSince(const LocalDate(2026, 12, 1)), {
      const LocalDate(2026, 12, 14),
    });
  });

  test('quiz answers and reading pages make the streak', () async {
    // Monday: a quiz answer. Tuesday: reading. Wednesday: nothing yet.
    final game = await h.startManche('m-musa-1');
    await h.answer(game, correct: true);
    h.nextDay();
    await RecordReadingPageUseCase(repository, h.clock)();
    h.nextDay();

    final summary = await LoadPracticeSummaryUseCase(
      repository,
      h.rules,
      h.clock,
    )();

    expect(summary.currentStreak, 2);
    expect(summary.todayDone, isFalse);
    expect(summary.week.take(3), [
      PracticeDayStatus.done,
      PracticeDayStatus.done,
      PracticeDayStatus.today,
    ]);
  });

  test('a page read across midnight counts on its day', () async {
    h.now = DateTime(2026, 12, 14, 23, 59, 58);
    await RecordReadingPageUseCase(repository, h.clock)();
    h.now = h.now.add(const Duration(seconds: 3));
    await RecordReadingPageUseCase(repository, h.clock)();

    expect(await repository.practicedDaysSince(const LocalDate(2026, 12, 1)), {
      const LocalDate(2026, 12, 14),
      const LocalDate(2026, 12, 15),
    });
  });

  test('the grace rule is read from the regles pack', () async {
    expect((await h.rules.rules()).gracePerWeek, 1);
  });
}
