import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wolof_quran/data/datasources/database_helper.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';

import '../../../support/quiz/test_database.dart';

const _quizTables = {
  'quiz_sessions',
  'quiz_answers',
  'quiz_review_cards',
  'quiz_manche_results',
  'daily_activity',
  'quiz_daily_picks',
  'quiz_audio_cache',
  'quiz_audio_download_queue',
  'quiz_listening_passages',
  'quiz_devine_stats',
  'quiz_devine_confusions',
  'reminder_cards',
  'reminder_daily',
  'quiz_surah_tests',
  'quiz_surah_medals',
  'quiz_discovered_verses',
  'quiz_duels',
  'quiz_badges',
  'quiz_mastery',
};

Future<Set<String>> _names(Database db, String type) async => {
  for (final row in await db.query(
    'sqlite_master',
    columns: ['name'],
    where: 'type = ?',
    whereArgs: [type],
  ))
    row['name'] as String,
};

Map<String, Object?> _session(String id, {String status = 'in_progress'}) => {
  'id': id,
  'kind': 'manche',
  'ref': 'm-musa-1',
  'content_version': 'v',
  'rules_json': '{}',
  'params_json': '{}',
  'items_json': '[]',
  'queue_json': '[]',
  'status': status,
  'created_at': 0,
  'updated_at': 0,
};

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'a new install creates the quiz tables at the current version',
    () async {
      final database = await TestDatabase.open();
      addTearDown(database.dispose);

      expect(await database.db.getVersion(), DatabaseHelper.schemaVersion);
      expect(DatabaseHelper.schemaVersion, 11);
      final tables = await _names(database.db, 'table');
      expect(tables, containsAll(_quizTables));
      expect(tables, containsAll(['reading_goals', 'bookmarks']));
      expect(
        await _names(database.db, 'index'),
        containsAll([
          'idx_quiz_sessions_in_progress',
          'idx_quiz_answers_knowledge',
          'idx_quiz_answers_date',
          'idx_quiz_review_cards_due',
          'idx_reminder_cards_viewed',
        ]),
      );
    },
  );

  test('migrating a v4 database keeps the reading goals', () async {
    final dir = await Directory.systemTemp.createTemp('quiz_migration');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'v4.db');

    // A database as version 4 of the app left it, with a reading goal.
    final schemaV4 = File('test/support/quiz/schema_v4.sql').readAsStringSync();
    final v4 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 4,
        onCreate: (db, _) async {
          final sql = schemaV4
              .split('\n')
              .where((line) => !line.startsWith('--'))
              .join('\n');
          for (final statement in sql.split(';')) {
            if (statement.trim().isNotEmpty) await db.execute(statement);
          }
        },
      ),
    );
    final goal = {
      'id': 'goal-1',
      'name': 'Khatm',
      'status': 'active',
      'start_page': 1,
      'total_pages': 604,
      'mushaf_edition': 'hafs',
      'start_date': '2026-12-01',
      'end_date': '2026-12-31',
      'reminder_enabled': 0,
      'created_at': 1,
      'updated_at': 2,
    };
    await v4.insert('reading_goals', goal);
    await v4.insert('reading_goal_pages', {
      'goal_id': 'goal-1',
      'page': 1,
      'validated_at': 3,
      'validation_id': 'val-1',
    });
    expect(await _names(v4, 'table'), isNot(contains('quiz_sessions')));
    await v4.close();

    final v5 = await DatabaseHelper.openForTesting(databaseFactoryFfi, path);
    addTearDown(v5.close);

    expect(await v5.getVersion(), DatabaseHelper.schemaVersion);
    expect(await _names(v5, 'table'), containsAll(_quizTables));
    final goals = await v5.query('reading_goals');
    expect(goals, hasLength(1));
    expect(goals.single, containsPair('name', 'Khatm'));
    expect(goals.single, containsPair('total_pages', 604));
    expect(await v5.query('reading_goal_pages'), hasLength(1));
  });

  test('migrating a v5 database keeps a game in progress', () async {
    final dir = await Directory.systemTemp.createTemp('quiz_migration_v5');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'v5.db');
    final v5 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 5,
        onCreate: (db, _) async {
          await QuizSchema.create(db);
          // As version 5 left it: no daily picks yet.
          await db.execute('DROP TABLE quiz_daily_picks');
        },
      ),
    );
    await v5.insert('quiz_sessions', _session('s1'));
    await v5.close();

    final v6 = await DatabaseHelper.openForTesting(databaseFactoryFfi, path);
    addTearDown(v6.close);

    expect(await v6.getVersion(), DatabaseHelper.schemaVersion);
    expect(await _names(v6, 'table'), contains('quiz_daily_picks'));
    expect(await v6.query('quiz_sessions'), hasLength(1));
  });

  test('migrating v6 keeps the daily question pick', () async {
    final dir = await Directory.systemTemp.createTemp('quiz_migration_v6');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'v6.db');
    final v6 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 6,
        onCreate: (db, _) async {
          await QuizSchema.create(db);
          for (final table in [
            QuizSchema.audioCache,
            QuizSchema.audioDownloadQueue,
            QuizSchema.listeningPassages,
            QuizSchema.devineStats,
            QuizSchema.devineConfusions,
          ]) {
            await db.execute('DROP TABLE $table');
          }
        },
      ),
    );
    await v6.insert(QuizSchema.dailyPicks, {
      'local_date': '2026-12-17',
      'question_id': 'musa-MS01-v1',
      'knowledge_key': 'recit:musa-MS01',
      'created_at': 1,
    });
    await v6.close();

    final v7 = await DatabaseHelper.openForTesting(databaseFactoryFfi, path);
    addTearDown(v7.close);
    expect(await v7.getVersion(), DatabaseHelper.schemaVersion);
    expect(await _names(v7, 'table'), containsAll(_quizTables));
    expect(await v7.query(QuizSchema.dailyPicks), hasLength(1));
  });

  group('constraints', () {
    late TestDatabase database;

    setUp(() async => database = await TestDatabase.open());
    tearDown(() => database.dispose());

    test('an attempt is stored once', () async {
      final answer = {
        'session_id': 's1',
        'item_index': 0,
        'attempt': 1,
        'question_id': 'musa-MS01-v1',
        'knowledge_key': 'recit:musa-MS01',
        'game': 'recits',
        'outcome': 'alone',
        'help_json': '{}',
        'chosen_index': 0,
        'answered_at': 0,
        'local_date': '2026-12-14',
      };
      await database.db.insert(QuizSchema.answers, answer);

      await expectLater(
        database.db.insert(QuizSchema.answers, answer),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        await database.db.insert(
          QuizSchema.answers,
          answer,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        ),
        0,
      );
      await database.db.insert(QuizSchema.answers, {...answer, 'attempt': 2});
      expect(await database.db.query(QuizSchema.answers), hasLength(2));
    });

    test('one game in progress per round', () async {
      await database.db.insert(QuizSchema.sessions, _session('a'));

      await expectLater(
        database.db.insert(QuizSchema.sessions, _session('b')),
        throwsA(isA<DatabaseException>()),
      );
      // Finished games of the same round are kept.
      await database.db.insert(
        QuizSchema.sessions,
        _session('c', status: 'completed'),
      );
      await database.db.insert(
        QuizSchema.sessions,
        _session('d', status: 'completed'),
      );
      expect(await database.db.query(QuizSchema.sessions), hasLength(3));
    });

    test('one review card per knowledge', () async {
      final card = {
        'knowledge_key': 'recit:musa-MS13',
        'game': 'recits',
        'step_index': 0,
        'due_date': '2026-12-15',
        'created_at': 0,
        'updated_at': 0,
      };
      await database.db.insert(QuizSchema.reviewCards, card);

      await expectLater(
        database.db.insert(QuizSchema.reviewCards, card),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  test('migrating a v8 database keeps the game in progress, the reminders '
      'and the records, and resumes the game', () async {
    final dir = await Directory.systemTemp.createTemp('quiz_v8');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'v8.db');
    final v8 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 8,
        onCreate: (db, _) async {
          await QuizSchema.create(db);
          // As version 8 left it.
          for (final table in [
            QuizSchema.surahTests,
            QuizSchema.surahMedals,
            QuizSchema.discoveredVerses,
          ]) {
            await db.execute('DROP TABLE $table');
          }
          await db.execute(
            'ALTER TABLE ${QuizSchema.sessions} DROP COLUMN context_json',
          );
        },
      ),
    );
    await v8.insert(QuizSchema.sessions, _session('s'));
    await v8.insert(QuizSchema.reminderCards, {
      'id': 'r',
      'kind': 'rappel',
      'kept_at': 5,
      'updated_at': 5,
    });
    await v8.insert(QuizSchema.devineStats, {
      'mode': 'ecoute',
      'level': 'facile',
      'best_score': 9,
      'updated_at': 1,
    });
    await v8.close();

    final v9 = await DatabaseHelper.openForTesting(databaseFactoryFfi, path);
    addTearDown(v9.close);
    expect(await v9.getVersion(), DatabaseHelper.schemaVersion);
    expect(await _names(v9, 'table'), containsAll(_quizTables));
    final session = (await v9.query(QuizSchema.sessions)).single;
    expect(session['status'], 'in_progress');
    expect(session['context_json'], isNull);
    expect((await v9.query(QuizSchema.reminderCards)).single['kept_at'], 5);
    expect((await v9.query(QuizSchema.devineStats)).single['best_score'], 9);
  });

  test('migrating a v9 database keeps the game in progress, the surah '
      'medals and the days of practice', () async {
    final dir = await Directory.systemTemp.createTemp('quiz_v9');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'v9.db');
    final v9 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 9,
        onCreate: (db, _) async {
          await QuizSchema.create(db);
          // As version 9 left it.
          await db.execute('DROP TABLE ${QuizSchema.duels}');
          await db.execute('DROP TABLE ${QuizSchema.badges}');
          await db.execute(
            'ALTER TABLE ${QuizSchema.dailyActivity} DROP COLUMN duels',
          );
        },
      ),
    );
    await v9.insert(QuizSchema.sessions, _session('s'));
    await v9.insert(QuizSchema.surahMedals, {'surah': 36, 'earned_at': 1});
    await v9.insert(QuizSchema.dailyActivity, {
      'local_date': '2026-12-14',
      'quiz_answers': 3,
      'reading_pages': 0,
    });
    await v9.close();

    final v10 = await DatabaseHelper.openForTesting(databaseFactoryFfi, path);
    addTearDown(v10.close);
    expect(await v10.getVersion(), 11);
    expect(await _names(v10, 'table'), containsAll(_quizTables));
    expect((await v10.query(QuizSchema.sessions)).single['id'], 's');
    expect((await v10.query(QuizSchema.surahMedals)).single['surah'], 36);
    final day = (await v10.query(QuizSchema.dailyActivity)).single;
    expect((day['quiz_answers'], day['duels']), (3, 0));
  });

  test('migrating a v10 database keeps the game in progress, the medals, the '
      'badges and the settled reviews', () async {
    final dir = await Directory.systemTemp.createTemp('quiz_v10');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'v10.db');
    final v10 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 10,
        onCreate: (db, _) async {
          await QuizSchema.create(db);
          // As version 10 left it.
          await db.execute('DROP TABLE ${QuizSchema.mastery}');
        },
      ),
    );
    await v10.insert(QuizSchema.sessions, _session('s'));
    await v10.insert(QuizSchema.surahMedals, {'surah': 36, 'earned_at': 1});
    await v10.insert(QuizSchema.badges, {'badge': 'un_mois', 'earned_at': 2});
    await v10.close();

    // Opened twice: the second time, nothing is left to migrate.
    for (var i = 0; i < 2; i++) {
      final v11 = await DatabaseHelper.openForTesting(databaseFactoryFfi, path);
      expect(await v11.getVersion(), 11);
      expect(await _names(v11, 'table'), containsAll(_quizTables));
      expect((await v11.query(QuizSchema.sessions)).single['id'], 's');
      expect((await v11.query(QuizSchema.surahMedals)).single['surah'], 36);
      expect((await v11.query(QuizSchema.badges)).single['badge'], 'un_mois');
      expect(await v11.query(QuizSchema.mastery), isEmpty);
      await v11.close();
    }
  });
}
