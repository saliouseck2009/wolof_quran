import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_progress_local_data_source.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';

import '../../../support/quiz/test_database.dart';

void main() {
  test('reset erases the Devine records and the waiting passages, keeps the '
      'reminders and the audio cache', () async {
    final database = await TestDatabase.open();
    addTearDown(database.dispose);
    final db = database.db;
    await db.insert(QuizSchema.devineStats, {
      'mode': 'ecoute',
      'level': 'facile',
      'best_score': 9,
      'updated_at': 1,
    });
    await db.insert(QuizSchema.devineConfusions, {
      'mode': 'ecoute',
      'excerpt_id': 'dv-1-facile',
      'correct_surah': 1,
      'chosen_surah': 2,
      'last_wrong_at': 1,
    });
    await db.insert(QuizSchema.listeningPassages, {
      'id': 'p',
      'surah': 1,
      'start_ayah': 1,
      'end_ayah': 5,
      'status': 'pending',
      'question_ids_json': '[]',
      'content_version': 'v',
      'created_at': 1,
      'updated_at': 1,
    });
    await db.insert(QuizSchema.surahTests, {
      'surah': 36,
      'start_ayah': 1,
      'end_ayah': 60,
      'updated_at': 1,
    });
    await db.insert(QuizSchema.surahMedals, {'surah': 36, 'earned_at': 1});
    await db.insert(QuizSchema.discoveredVerses, {
      'surah': 36,
      'ayah': 1,
      'first_seen_at': 1,
    });
    await db.insert(QuizSchema.reminderCards, {
      'id': 'r',
      'kind': 'rappel',
      'kept_at': 1,
      'updated_at': 1,
    });
    await db.insert(QuizSchema.audioCache, {
      'cache_key': 'k',
      'reciter_id': 'basfar',
      'bitrate_kbps': 32,
      'surah': 1,
      'ayah': 1,
      'relative_path': 'k.mp3',
      'bytes': 1,
      'source': 'everyayah',
      'verified_at': 1,
      'last_used_at': 1,
    });

    await db.insert(QuizSchema.duels, {
      'id': 'd',
      'played_at': 1,
      'local_date': '2026-12-14',
      'theme': 'tout',
      'question_count': 5,
      'score_1': 10,
      'score_2': 20,
      'correct_1': 1,
      'correct_2': 2,
    });
    for (final badge in ['une_semaine', 'un_mois', 'defi_reussi']) {
      await db.insert(QuizSchema.badges, {'badge': badge, 'earned_at': 1});
    }

    await QuizProgressLocalDataSource(() async => db).clear();

    // Earned with the days of practice, which are kept.
    expect(
      {for (final row in await db.query(QuizSchema.badges)) row['badge']},
      {'une_semaine', 'un_mois'},
    );

    for (final table in [
      QuizSchema.devineStats,
      QuizSchema.devineConfusions,
      QuizSchema.listeningPassages,
      QuizSchema.surahTests,
      QuizSchema.surahMedals,
      QuizSchema.discoveredVerses,
      QuizSchema.duels,
    ]) {
      expect(await db.query(table), isEmpty, reason: table);
    }
    expect(await db.query(QuizSchema.reminderCards), hasLength(1));
    expect(await db.query(QuizSchema.audioCache), hasLength(1));
  });

  // The tests run on a recent sqlite and would not see the failure.
  test('no UPSERT in the code: Android 10 and older cannot run it', () {
    final upsert = RegExp(r'ON\s+CONFLICT\s*\(', caseSensitive: false);
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    expect([
      for (final file in files)
        if (upsert.hasMatch(file.readAsStringSync())) file.path,
    ], isEmpty);
  });
}
