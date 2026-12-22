import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/quiz/quiz_badge.dart';
import '../../../domain/repositories/quiz/badge_repository.dart';
import '../../datasources/quiz/quiz_schema.dart';

class BadgeRepositoryImpl implements BadgeRepository {
  final Future<Database> Function() _database;

  BadgeRepositoryImpl(this._database);

  @override
  Future<Map<QuizBadge, ({DateTime earnedAt, bool announced})>> earned() async {
    final db = await _database();
    final rows = await db.query(QuizSchema.badges);
    return {
      for (final row in rows)
        for (final badge in QuizBadge.values)
          if (badge.id == row['badge'])
            badge: (
              earnedAt: DateTime.fromMillisecondsSinceEpoch(
                row['earned_at']! as int,
              ),
              announced: row['announced_at'] != null,
            ),
    };
  }

  @override
  Future<void> earn(Iterable<QuizBadge> badges, DateTime at) async {
    if (badges.isEmpty) return;
    final batch = (await _database()).batch();
    for (final badge in badges) {
      batch.insert(QuizSchema.badges, {
        'badge': badge.id,
        'earned_at': at.millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> markAnnounced(Iterable<QuizBadge> badges, DateTime at) async {
    if (badges.isEmpty) return;
    final batch = (await _database()).batch();
    for (final badge in badges) {
      batch.update(
        QuizSchema.badges,
        {'announced_at': at.millisecondsSinceEpoch},
        where: 'badge = ? AND announced_at IS NULL',
        whereArgs: [badge.id],
      );
    }
    await batch.commit(noResult: true);
  }
}
