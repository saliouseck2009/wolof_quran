import 'package:sqflite/sqflite.dart';

import '../../../domain/repositories/quiz/duel_repository.dart';
import '../../datasources/quiz/quiz_schema.dart';

class DuelRepositoryImpl implements DuelRepository {
  final Future<Database> Function() _database;

  DuelRepositoryImpl(this._database);

  @override
  Future<void> save(DuelRecord duel) async {
    final db = await _database();
    await db.transaction((txn) async {
      final known = await txn.query(
        QuizSchema.duels,
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [duel.id],
      );
      if (known.isNotEmpty) return;
      final day = duel.localDate.toIso();
      await txn.insert(QuizSchema.duels, {
        'id': duel.id,
        'played_at': duel.playedAt.millisecondsSinceEpoch,
        'local_date': day,
        'theme': duel.theme,
        'question_count': duel.questionCount,
        'score_1': duel.scores.$1,
        'score_2': duel.scores.$2,
        'correct_1': duel.correct.$1,
        'correct_2': duel.correct.$2,
      });
      await txn.rawInsert(
        'INSERT OR IGNORE INTO ${QuizSchema.dailyActivity} (local_date) '
        'VALUES (?)',
        [day],
      );
      await txn.rawUpdate(
        'UPDATE ${QuizSchema.dailyActivity} SET duels = duels + 1 '
        'WHERE local_date = ?',
        [day],
      );
    });
  }
}
