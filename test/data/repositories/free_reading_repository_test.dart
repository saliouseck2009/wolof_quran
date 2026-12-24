import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/datasources/database_helper.dart';
import 'package:wolof_quran/data/repositories/free_reading_repository_impl.dart';
import 'package:wolof_quran/domain/entities/free_reading_day.dart';

import '../../support/quiz/test_database.dart';

void main() {
  const day = LocalDate(2026, 12, 24);
  late TestDatabase database;
  late FreeReadingRepositoryImpl repository;

  setUp(() async {
    database = await TestDatabase.open();
    repository = FreeReadingRepositoryImpl(
      () async => database.db,
      now: () => DateTime(2026, 12, 24, 21),
    );
  });
  tearDown(() => database.dispose());

  Future<List<Map<String, Object?>>> rows() =>
      database.db.query(DatabaseHelper.readingSessionsTable);

  test('one row a day, a page once, the time added up', () async {
    await repository.add(day, page: 12, active: const Duration(seconds: 40));
    await repository.add(day, page: 11, active: const Duration(seconds: 30));
    final stored = await repository.add(
      day,
      page: 12,
      active: const Duration(seconds: 5),
    );

    const expected = FreeReadingDay(
      day: day,
      pages: {11, 12},
      active: Duration(seconds: 75),
    );
    expect(stored, expected);
    expect(await repository.day(day), expected);
    expect((await rows()).single['pages_viewed_json'], '[11,12]');
  });

  test('time without a page leaves no trace, then joins the day', () async {
    const time = Duration(seconds: 20);
    expect(await repository.add(day, active: time), isNull);
    expect(await rows(), isEmpty);

    await repository.add(day, page: 1);
    expect((await repository.add(day, active: time))!.active, time);
  });

  test('a page taken back; a day without a page is forgotten', () async {
    await repository.add(day, page: 1);
    await repository.add(day, page: 2);
    expect((await repository.removePage(day, 1))!.pages, {2});
    expect((await repository.removePage(day, 99))!.pages, {2});
    expect(await repository.removePage(day, 2), isNull);
    expect(await repository.removePage(day, 2), isNull);
    expect(await rows(), isEmpty);
  });

  test('two writes at once both count', () async {
    await Future.wait([
      for (var page = 1; page <= 20; page++)
        repository.add(day, page: page, active: const Duration(seconds: 1)),
    ]);
    final stored = (await repository.day(day))!;
    expect(stored.pages.length, 20);
    expect(stored.active, const Duration(seconds: 20));
  });

  test('days come oldest first, without the sessions of the goals', () async {
    await database.db.insert(DatabaseHelper.readingSessionsTable, {
      'id': 'a-session',
      'goal_id': 'a-goal',
      'started_at': 1,
      'active_ms': 60000,
      'pages_viewed_json': '[1,2,3]',
    });
    await repository.add(day, page: 5);
    await repository.add(day.addDays(-30), page: 4);

    expect(await repository.days(), [
      FreeReadingDay(day: day.addDays(-30), pages: const {4}),
      const FreeReadingDay(day: day, pages: {5}),
    ]);
  });
}
