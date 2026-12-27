import 'package:sqflite/sqflite.dart';

import '../../../core/reading/local_date.dart';
import '../../../domain/entities/quiz/mastery.dart';
import '../../../domain/entities/quiz/progress/knowledge_key.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import 'quiz_schema.dart';

/// The rows of `quiz_mastery`, one per thing to know.
abstract final class QuizMasteryRows {
  static MasteryState stateOf(Map<String, Object?> row) => MasteryState(
    rightInRow: row['right_in_row']! as int,
    learnedOn: LocalDate.tryParse(row['learned_on'] as String?),
    confirmedOn: LocalDate.tryParse(row['confirmed_on'] as String?),
    checkStep: row['check_step']! as int,
    checkOn: LocalDate.tryParse(row['check_on'] as String?),
    lapses: row['lapses']! as int,
  );

  /// The surah of `verset:67:3`, `oreille:67:3` or `numero:67`.
  static int surahOf(KnowledgeKey key) => int.parse(key.value.split(':')[1]);

  /// Creates the row of [key] when there is none (no UPSERT on the sqlite of
  /// Android 7).
  static Future<void> ensure(
    DatabaseExecutor db,
    KnowledgeKey key,
    int nowMs,
  ) => db.insert(QuizSchema.mastery, {
    'key': key.value,
    'surah': surahOf(key),
    'updated_at': nowMs,
  }, conflictAlgorithm: ConflictAlgorithm.ignore);

  /// What an answer to [item] changes, and the medal of the surah once all
  /// the verses frozen with the game (`medal_keys`) are confirmed. A medal
  /// earned stays earned.
  static Future<void> answer(
    DatabaseExecutor txn, {
    required QuizSession session,
    required QuizItem item,
    required MasteryStage stage,
    required bool right,
    required LocalDate today,
    required int nowMs,
  }) async {
    final key = item.knowledgeKey;
    await ensure(txn, key, nowMs);
    final before = stateOf(
      (await txn.query(
        QuizSchema.mastery,
        where: 'key = ?',
        whereArgs: [key.value],
      )).single,
    );
    final after = before.answered(
      stage,
      direction: MasteryDirection.fromId(item.context['format']!),
      right: right,
      today: today,
      checkDays: [
        ...(session.context['check_days'] as List? ?? const []).cast<int>(),
      ],
    );
    await txn.update(
      QuizSchema.mastery,
      {
        'right_in_row': after.rightInRow,
        'learned_on': after.learnedOn?.toIso(),
        'confirmed_on': after.confirmedOn?.toIso(),
        'check_step': after.checkStep,
        'check_on': after.checkOn?.toIso(),
        'lapses': after.lapses,
        'updated_at': nowMs,
      },
      where: 'key = ?',
      whereArgs: [key.value],
    );
    if (before.isConfirmed || !after.isConfirmed) return;

    final wanted = {
      ...(session.context['medal_keys'] as List? ?? const []).cast<String>(),
    };
    if (wanted.isEmpty) return;
    final surah = surahOf(key);
    final confirmed = {
      for (final row in await txn.query(
        QuizSchema.mastery,
        columns: ['key'],
        where: 'surah = ? AND confirmed_on IS NOT NULL',
        whereArgs: [surah],
      ))
        row['key'],
    };
    if (!confirmed.containsAll(wanted)) return;
    await txn.insert(QuizSchema.surahMedals, {
      'surah': surah,
      'earned_at': nowMs,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }
}
