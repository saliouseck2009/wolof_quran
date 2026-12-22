import 'package:sqflite/sqflite.dart';

import '../../../core/reading/local_date.dart';
import '../../../domain/entities/quiz/performance.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/repositories/quiz/performance_repository.dart';
import '../../datasources/quiz/quiz_schema.dart';

class PerformanceRepositoryImpl implements PerformanceRepository {
  final Future<Database> Function() _database;

  PerformanceRepositoryImpl(this._database);

  /// `game` of the answers given in a revision.
  static const _revision = 'revision';

  @override
  Future<AnswerFigures> figures({LocalDate? from}) async {
    final db = await _database();
    final rows = await db.rawQuery(
      'SELECT '
      'SUM(CASE WHEN game != ? THEN 1 ELSE 0 END) AS questions, '
      'SUM(CASE WHEN game != ? AND outcome = ? THEN 1 ELSE 0 END) AS alone, '
      'SUM(CASE WHEN game = ? AND outcome != ? THEN 1 ELSE 0 END) '
      'AS recovered '
      'FROM ${QuizSchema.answers} WHERE attempt = 1'
      '${from == null ? '' : ' AND local_date >= ?'}',
      [
        _revision,
        _revision,
        AnswerOutcome.alone.storageName,
        _revision,
        AnswerOutcome.wrong.storageName,
        ?from?.toIso(),
      ],
    );
    final row = rows.single;
    return AnswerFigures(
      questions: row['questions'] as int? ?? 0,
      alone: row['alone'] as int? ?? 0,
      recovered: row['recovered'] as int? ?? 0,
    );
  }

  @override
  Future<Map<LocalDate, int>> questionsPerDay(LocalDate from) async {
    final db = await _database();
    final rows = await db.rawQuery(
      'SELECT local_date, COUNT(*) AS n FROM ${QuizSchema.answers} '
      'WHERE attempt = 1 AND game != ? AND local_date >= ? '
      'GROUP BY local_date',
      [_revision, from.toIso()],
    );
    return {
      for (final row in rows)
        ?LocalDate.tryParse(row['local_date'] as String?): row['n']! as int,
    };
  }

  @override
  Future<Map<String, int>> finishedManches(LocalDate from) async {
    final db = await _database();
    final rows = await db.rawQuery(
      'SELECT ref, COUNT(*) AS n FROM ${QuizSchema.sessions} '
      'WHERE kind = ? AND status = ? AND completed_at >= ? GROUP BY ref',
      [
        QuizSessionKind.manche.storageName,
        QuizSessionStatus.completed.storageName,
        from.toDateTime().millisecondsSinceEpoch,
      ],
    );
    return {for (final row in rows) row['ref']! as String: row['n']! as int};
  }

  @override
  Future<int> masteredCards() => _count(
    'SELECT COUNT(*) FROM ${QuizSchema.reviewCards} WHERE mastered = 1',
  );

  @override
  Future<int> duelsWon() => _count(
    'SELECT COUNT(*) FROM ${QuizSchema.duels} WHERE score_1 > score_2',
  );

  Future<int> _count(String sql) async =>
      Sqflite.firstIntValue(await (await _database()).rawQuery(sql)) ?? 0;
}
