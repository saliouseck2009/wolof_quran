import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/quiz/devine_catalog.dart';
import 'quiz_schema.dart';

class QuizDevineStats {
  const QuizDevineStats({
    required this.level,
    required this.bestScore,
    required this.bestStreak,
    required this.qualifyingStreak,
  });

  final String level;
  final int bestScore;
  final int bestStreak;
  final int qualifyingStreak;
}

class QuizDevineConfusion {
  const QuizDevineConfusion({
    required this.excerptId,
    required this.correctSurah,
    required this.chosenSurah,
  });

  final String excerptId;
  final int correctSurah;
  final int chosenSurah;
}

class QuizDevineLocalDataSource {
  QuizDevineLocalDataSource(this.database, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final Database database;
  final DateTime Function() _now;

  Future<Set<String>> playedExcerptIds(String mode) async {
    final rows = await database.rawQuery(
      '''
      SELECT DISTINCT question_id FROM ${QuizSchema.answers}
      WHERE game = 'devine' AND knowledge_key LIKE ?
    ''',
      ['devine:%:$mode'],
    );
    return {for (final row in rows) row['question_id'] as String};
  }

  Future<QuizDevineStats> currentStats(String mode) async {
    final rows = await database.query(
      QuizSchema.devineStats,
      where: 'mode = ?',
      whereArgs: [mode],
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) {
      return const QuizDevineStats(
        level: 'facile',
        bestScore: 0,
        bestStreak: 0,
        qualifyingStreak: 0,
      );
    }
    final row = rows.single;
    return QuizDevineStats(
      level: row['level'] as String,
      bestScore: row['best_score'] as int,
      bestStreak: row['best_streak'] as int,
      qualifyingStreak: row['qualifying_streak'] as int,
    );
  }

  Future<QuizDevineStats> recordSeries({
    required String mode,
    required String level,
    required int score,
    required int streak,
    required int freshExcerpts,
    required int promotionScore,
    List<QuizDevineConfusion> confusions = const [],
  }) async {
    return database.transaction((txn) async {
      final previous = await txn.query(
        QuizSchema.devineStats,
        where: 'mode = ? AND level = ?',
        whereArgs: [mode, level],
        limit: 1,
      );
      final old = previous.isEmpty ? null : previous.single;
      final transition = nextDevineLevel(
        level: level,
        qualifyingStreak: old?['qualifying_streak'] as int? ?? 0,
        score: score,
        freshExcerpts: freshExcerpts,
        promotionScore: promotionScore,
      );
      final last = await txn.rawQuery(
        'SELECT COALESCE(MAX(updated_at), 0) AS value FROM ${QuizSchema.devineStats}',
      );
      final timestamp = _now().millisecondsSinceEpoch;
      final recordedAt = timestamp > (last.single['value'] as int)
          ? timestamp
          : (last.single['value'] as int) + 1;
      await txn.insert(QuizSchema.devineStats, {
        'mode': mode,
        'level': level,
        'best_score': score > (old?['best_score'] as int? ?? 0)
            ? score
            : (old?['best_score'] as int? ?? 0),
        'best_streak': streak > (old?['best_streak'] as int? ?? 0)
            ? streak
            : (old?['best_streak'] as int? ?? 0),
        'qualifying_streak': transition.qualifyingStreak,
        'updated_at': recordedAt,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      if (transition.level != level) {
        final nextRows = await txn.query(
          QuizSchema.devineStats,
          where: 'mode = ? AND level = ?',
          whereArgs: [mode, transition.level],
          limit: 1,
        );
        final next = nextRows.isEmpty ? null : nextRows.single;
        await txn.insert(QuizSchema.devineStats, {
          'mode': mode,
          'level': transition.level,
          'best_score': next?['best_score'] as int? ?? 0,
          'best_streak': next?['best_streak'] as int? ?? 0,
          'qualifying_streak': 0,
          'updated_at': recordedAt + 1,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final confusion in confusions) {
        await txn.insert(QuizSchema.devineConfusions, {
          'mode': mode,
          'excerpt_id': confusion.excerptId,
          'correct_surah': confusion.correctSurah,
          'chosen_surah': confusion.chosenSurah,
          'wrong_count': 0,
          'last_wrong_at': recordedAt,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
        await txn.rawUpdate(
          '''
          UPDATE ${QuizSchema.devineConfusions}
          SET wrong_count = wrong_count + 1, last_wrong_at = ?
          WHERE mode = ? AND excerpt_id = ? AND chosen_surah = ?
        ''',
          [recordedAt, mode, confusion.excerptId, confusion.chosenSurah],
        );
      }
      final currentRows = await txn.query(
        QuizSchema.devineStats,
        where: 'mode = ? AND level = ?',
        whereArgs: [mode, transition.level],
        limit: 1,
      );
      final current = currentRows.single;
      return QuizDevineStats(
        level: transition.level,
        bestScore: current['best_score'] as int,
        bestStreak: current['best_streak'] as int,
        qualifyingStreak: current['qualifying_streak'] as int,
      );
    });
  }
}
