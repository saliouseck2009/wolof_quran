import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/quiz/surah_test.dart';
import '../../../domain/repositories/quiz/surah_test_repository.dart';
import '../../datasources/quiz/quiz_schema.dart';

class SurahTestRepositoryImpl implements SurahTestRepository {
  final Future<Database> Function() _database;

  SurahTestRepositoryImpl(this._database);

  static DateTime _time(Object? ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms! as int, isUtc: true);

  @override
  Future<List<SurahTestResult>> results(int surah) async {
    final rows = await (await _database()).query(
      QuizSchema.surahTests,
      where: 'surah = ?',
      whereArgs: [surah],
      orderBy: 'start_ayah',
    );
    return [
      for (final row in rows)
        SurahTestResult(
          part: SurahTestPart(
            surah,
            row['start_ayah']! as int,
            row['end_ayah']! as int,
          ),
          attempts: row['attempts']! as int,
          lastScore: row['last_score']! as int,
          bestScore: row['best_score']! as int,
          questionCount: row['question_count']! as int,
          firstPassedAt: row['first_passed_at'] == null
              ? null
              : _time(row['first_passed_at']),
          reviewPending: row['review_pending'] == 1,
        ),
    ];
  }

  @override
  Future<Map<int, DateTime>> medals() async => {
    for (final row in await (await _database()).query(
      QuizSchema.surahMedals,
      orderBy: 'earned_at',
    ))
      row['surah']! as int: _time(row['earned_at']),
  };

  @override
  Future<Map<String, DateTime>> discoveredVerses() async => {
    for (final row in await (await _database()).query(
      QuizSchema.discoveredVerses,
    ))
      '${row['surah']}:${row['ayah']}': _time(row['first_seen_at']),
  };

  @override
  Future<void> markReviewed(SurahTestPart part) async {
    await (await _database()).update(
      QuizSchema.surahTests,
      {'review_pending': 0},
      where: 'surah = ? AND start_ayah = ? AND end_ayah = ?',
      whereArgs: [part.surah, part.start, part.end],
    );
  }
}
