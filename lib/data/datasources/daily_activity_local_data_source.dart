import 'package:sqflite/sqflite.dart';

import '../../core/reading/local_date.dart';
import 'quiz/quiz_schema.dart';

/// `daily_activity` in sqflite: one row per local day.
class DailyActivityLocalDataSource {
  final Future<Database> Function() _database;

  DailyActivityLocalDataSource(this._database);

  Future<void> addReadingPage(LocalDate day) async {
    final db = await _database();
    // No UPSERT on Android 7's sqlite.
    await db.transaction((txn) async {
      await txn.rawInsert(
        'INSERT OR IGNORE INTO ${QuizSchema.dailyActivity} (local_date) '
        'VALUES (?)',
        [day.toIso()],
      );
      await txn.rawUpdate(
        'UPDATE ${QuizSchema.dailyActivity} '
        'SET reading_pages = reading_pages + 1 WHERE local_date = ?',
        [day.toIso()],
      );
    });
  }

  Future<Set<LocalDate>> practicedDaysSince(LocalDate from) async {
    final db = await _database();
    final rows = await db.query(
      QuizSchema.dailyActivity,
      columns: ['local_date'],
      where:
          'local_date >= ? AND (quiz_answers > 0 '
          'OR reading_pages > 0 OR duels > 0)',
      whereArgs: [from.toIso()],
    );
    return {
      for (final row in rows) ?LocalDate.tryParse(row['local_date'] as String?),
    };
  }
}
