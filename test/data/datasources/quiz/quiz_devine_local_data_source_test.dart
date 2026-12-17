import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_devine_local_data_source.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';

import '../../../support/quiz/test_database.dart';

void main() {
  test('records stay separate by mode and two strong series promote', () async {
    final db = await TestDatabase.open();
    addTearDown(db.dispose);
    final data = QuizDevineLocalDataSource(
      db.db,
      now: () => DateTime.utc(2026, 12, 17),
    );
    expect((await data.currentStats('ecoute')).level, 'facile');
    await data.recordSeries(
      mode: 'ecoute',
      level: 'facile',
      score: 8,
      streak: 5,
      freshExcerpts: 7,
      promotionScore: 8,
    );
    expect((await data.currentStats('ecoute')).qualifyingStreak, 1);
    await data.recordSeries(
      mode: 'ecoute',
      level: 'facile',
      score: 9,
      streak: 6,
      freshExcerpts: 8,
      promotionScore: 8,
    );
    expect((await data.currentStats('ecoute')).level, 'moyen');
    expect((await data.currentStats('lecture')).level, 'facile');
    final rows = await db.db.query(
      QuizSchema.devineStats,
      where: 'mode = ? AND level = ?',
      whereArgs: ['ecoute', 'facile'],
    );
    expect(rows.single['best_score'], 9);
    expect(rows.single['best_streak'], 6);
  });

  test(
    'a weak series demotes and a confusion is counted once per answer',
    () async {
      final db = await TestDatabase.open();
      addTearDown(db.dispose);
      final data = QuizDevineLocalDataSource(db.db);
      const confusion = QuizDevineConfusion(
        excerptId: 'dv-2-moyen',
        correctSurah: 2,
        chosenSurah: 3,
      );
      await data.recordSeries(
        mode: 'lecture',
        level: 'moyen',
        score: 4,
        streak: 2,
        freshExcerpts: 10,
        promotionScore: 8,
        confusions: [confusion],
      );
      expect((await data.currentStats('lecture')).level, 'facile');
      await data.recordSeries(
        mode: 'lecture',
        level: 'facile',
        score: 7,
        streak: 4,
        freshExcerpts: 10,
        promotionScore: 8,
        confusions: [confusion],
      );
      final rows = await db.db.query(QuizSchema.devineConfusions);
      expect(rows, hasLength(1));
      expect(rows.single['wrong_count'], 2);
    },
  );
}
