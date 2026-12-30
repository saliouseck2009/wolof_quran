import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/datasources/backup/backup_contents.dart';
import 'package:wolof_quran/data/datasources/database_helper.dart';
import 'package:wolof_quran/data/repositories/free_reading_repository_impl.dart';
import 'package:wolof_quran/data/repositories/progress_backup_repository_impl.dart';
import 'package:wolof_quran/domain/entities/backup/progress_backup.dart';
import 'package:wolof_quran/domain/entities/free_reading_day.dart';

import '../../support/quiz/test_database.dart';

/// One phone: its database, its settings and its temporary folder.
class _Phone {
  final TestDatabase base;
  final SharedPreferences settings;
  final ProgressBackupRepositoryImpl backups;

  _Phone(this.base, this.settings, this.backups);

  Database get db => base.db;

  Future<Map<String, List<Map<String, Object?>>>> contents([
    List<String> tables = BackupContents.tables,
  ]) async => {
    for (final table in tables) table: await db.query(table, orderBy: 'rowid'),
  };
}

final _now = DateTime(2026, 12, 24, 9, 30);

Future<_Phone> _phone(Map<String, Object> settings) async {
  final base = await TestDatabase.open();
  addTearDown(base.dispose);
  SharedPreferences.setMockInitialValues(settings);
  SharedPreferences.resetStatic();
  final prefs = await SharedPreferences.getInstance();
  return _Phone(
    base,
    prefs,
    ProgressBackupRepositoryImpl(
      database: () async => base.db,
      settings: prefs,
      temporary: () async => Directory(p.join(base.dir.path, 'tmp')),
      factory: databaseFactoryFfi,
      now: () => _now,
    ),
  );
}

/// Fills every column of [count] rows of [table], whatever it holds.
Future<void> _fill(Database db, String table, {int count = 3}) async {
  final columns = await db.rawQuery('PRAGMA table_info($table)');
  final batch = db.batch();
  for (var row = 1; row <= count; row++) {
    batch.insert(table, {
      for (final column in columns)
        column['name']! as String: switch (column['type']) {
          'INTEGER' => row,
          'REAL' => row + 0.5,
          _ => '${column['name']} « $row » السورة',
        },
    });
  }
  await batch.commit(noResult: true);
}

Future<void> _fillAll(Database db) async {
  for (final table in BackupContents.tables) {
    await _fill(db, table);
  }
}

Matcher _refused(BackupError error) =>
    throwsA(isA<BackupException>().having((e) => e.error, 'error', error));

void main() {
  setUpAll(sqfliteFfiInit);

  test('every table of the app is either saved or left on the phone', () async {
    final phone = await _phone({});
    final tables = {
      for (final row in await phone.db.query(
        'sqlite_master',
        where: "type = 'table' AND name NOT LIKE 'sqlite_%'",
      ))
        row['name']! as String,
    }..remove('android_metadata');
    final sorted = [...BackupContents.tables, ...BackupContents.deviceTables];
    expect(sorted.toSet(), tables);
    expect(sorted.length, tables.length, reason: 'a table is listed twice');
  });

  test('a new phone gets everything back, and only that', () async {
    final old = await _phone({
      'app_language': 'fr',
      'selected_theme_mode': 2,
      'ayah_font_size': 31.5,
      'quiz_reminder_enabled': true,
      'quiz_medals_seen': ['surah-114', 'recit-musa'],
      'surah_last_place': '15:27',
      // Never in the file.
      'analytics_consent': true,
      'remote_support_config': '{}',
    });
    await _fillAll(old.db);
    // More than one page of answers.
    await old.db.delete('quiz_answers');
    await _fill(old.db, 'quiz_answers', count: 1234);
    await _fill(old.db, 'downloaded_surahs');
    final file = await old.backups.create();
    expect(p.basename(file), 'coran-wolof-2026-12-24.backup');
    final before = await old.contents();
    expect(before['quiz_answers'], hasLength(1234));

    final phone = await _phone({
      'app_language': 'en',
      'mushaf_last_read_page': 12,
      'analytics_consent': false,
    });
    await _fill(phone.db, 'quiz_answers', count: 7);
    await _fill(phone.db, 'quiz_audio_cache');
    final audio = await phone.contents(BackupContents.deviceTables);

    final backup = await phone.backups.open(file);
    expect(backup.createdAt, _now.toUtc());
    expect(backup.summary.goals, 3);
    expect(backup.summary.bookmarks, 3);
    expect(backup.summary.answers, 1234);
    expect((await phone.backups.current()).answers, 7);
    await phone.backups.restore(backup);

    expect(await phone.contents(), before);
    expect(await phone.contents(BackupContents.deviceTables), audio);
    expect(File(backup.path).existsSync(), isFalse);
    final settings = phone.settings;
    expect(settings.getString('app_language'), 'fr');
    expect(settings.getInt('selected_theme_mode'), 2);
    expect(settings.getDouble('ayah_font_size'), 31.5);
    expect(settings.getBool('quiz_reminder_enabled'), isTrue);
    expect(settings.getStringList('quiz_medals_seen'), [
      'surah-114',
      'recit-musa',
    ]);
    expect(settings.getString('surah_last_place'), '15:27');
    expect(settings.get('mushaf_last_read_page'), isNull);
    expect(settings.getBool('analytics_consent'), isFalse);
    expect(settings.get('remote_support_config'), isNull);
  });

  test('a phone without progress says so', () async {
    final phone = await _phone({});
    final summary = await phone.backups.current();
    expect(summary.isEmpty, isTrue);
    expect(summary.lastActivity, isNull);
    // An empty file is still a file that can be restored.
    final backup = await phone.backups.open(await phone.backups.create());
    expect(backup.summary, summary);
  });

  test('pages read without any goal are progress too', () async {
    final old = await _phone({});
    final readAt = DateTime(2026, 12, 20, 21, 15);
    const day = LocalDate(2026, 12, 20);
    FreeReadingRepositoryImpl freeReading(_Phone phone) =>
        FreeReadingRepositoryImpl(() async => phone.db, now: () => readAt);
    await freeReading(old).add(day, page: 50);
    expect((await old.backups.current()).lastActivity, readAt);
    final file = await old.backups.create();

    final phone = await _phone({});
    final backup = await phone.backups.open(file);
    expect(backup.summary.isEmpty, isFalse);
    await phone.backups.restore(backup);
    expect(await freeReading(phone).days(), [
      const FreeReadingDay(day: day, pages: {50}),
    ]);
  });

  group('A file that cannot be used is refused, and nothing changes:', () {
    late _Phone phone;
    late List<int> good;
    late Map<String, List<Map<String, Object?>>> before;

    setUp(() async {
      phone = await _phone({'app_language': 'fr'});
      await _fillAll(phone.db);
      good = File(await phone.backups.create()).readAsBytesSync();
      before = await phone.contents();
    });

    Future<String> write(List<int> bytes) async {
      final file = File(p.join(phone.base.dir.path, 'chosen'));
      await file.writeAsBytes(bytes);
      return file.path;
    }

    Future<void> refused(List<int> bytes, BackupError error) async {
      await expectLater(
        phone.backups.open(await write(bytes)),
        _refused(error),
      );
      expect(await phone.contents(), before);
      expect(phone.settings.getString('app_language'), 'fr');
      expect(
        Directory(p.join(phone.base.dir.path, 'tmp', 'backup_in')).existsSync(),
        isFalse,
      );
    }

    /// The good file, with its database changed by [change].
    Future<List<int>> altered(Future<void> Function(Database db) change) async {
      final path = p.join(phone.base.dir.path, 'altered.db');
      await File(path).writeAsBytes(gzip.decode(good));
      final db = await databaseFactoryFfi.openDatabase(path);
      await change(db);
      await db.close();
      return gzip.encode(File(path).readAsBytesSync());
    }

    test('empty', () => refused([], BackupError.unreadable));

    test(
      'another kind of file',
      () => refused(Uint8List(5000), BackupError.unreadable),
    );

    test(
      'another compressed file',
      () => refused(gzip.encode(List.filled(5000, 65)), BackupError.unreadable),
    );

    test('cut anywhere', () async {
      for (final length in [
        3,
        good.length ~/ 10,
        good.length ~/ 2,
        good.length - 20,
        good.length - 8,
        good.length - 4,
        good.length - 1,
      ]) {
        await refused(good.sublist(0, length), BackupError.unreadable);
      }
    });

    test('one byte changed', () async {
      for (final part in [0.2, 0.5, 0.8]) {
        final bytes = [...good];
        bytes[(bytes.length * part).floor()] ^= 0xff;
        await refused(bytes, BackupError.unreadable);
      }
    });

    test('the database of another app', () async {
      await refused(
        await altered(
          (db) => db.update('backup_info', {
            'value': 'other',
          }, where: "key = 'app'"),
        ),
        BackupError.unreadable,
      );
    });

    test('a database without its own table', () async {
      await refused(
        await altered((db) async {
          await db.execute('DROP TABLE backup_info');
        }),
        BackupError.unreadable,
      );
    });

    test('a later version of the app', () async {
      await refused(
        await altered((db) => db.setVersion(DatabaseHelper.schemaVersion + 1)),
        BackupError.newer,
      );
      await refused(
        await altered(
          (db) =>
              db.update('backup_info', {'value': '2'}, where: "key = 'format'"),
        ),
        BackupError.newer,
      );
    });

    test('a restoration that fails halfway puts everything back', () async {
      final bytes = await altered((db) async {
        // One of the last tables: the first ones are already replaced.
        await db.execute('ALTER TABLE quiz_mastery ADD COLUMN extra TEXT');
        await db.delete('bookmarks');
      });
      final backup = await phone.backups.open(await write(bytes));
      await expectLater(phone.backups.restore(backup), throwsA(anything));
      expect(await phone.contents(), before);
      expect(phone.settings.getString('app_language'), 'fr');
    });

    test('settings of the wrong type are left out', () async {
      final bytes = await altered(
        (db) => db.update('backup_info', {
          'value':
              '{"app_language": 3, "quiz_helps": "yes", '
              '"ayah_font_size": 30, "analytics_consent": true}',
        }, where: "key = 'settings'"),
      );
      final backup = await phone.backups.open(await write(bytes));
      await phone.backups.restore(backup);
      expect(phone.settings.get('app_language'), isNull);
      expect(phone.settings.get('quiz_helps'), isNull);
      expect(phone.settings.getDouble('ayah_font_size'), 30);
      expect(phone.settings.get('analytics_consent'), isNull);
    });
  });

  test('a file of an earlier version is brought up to date', () async {
    final phone = await _phone({});
    await _fillAll(phone.db);
    final good = File(await phone.backups.create()).readAsBytesSync();
    // As version 10 would have written it: without the mastery table.
    final path = p.join(phone.base.dir.path, 'v10.db');
    await File(path).writeAsBytes(gzip.decode(good));
    final db = await databaseFactoryFfi.openDatabase(path);
    await db.execute('DROP TABLE quiz_mastery');
    await db.setVersion(10);
    await db.close();
    final file = File(p.join(phone.base.dir.path, 'v10.backup'));
    await file.writeAsBytes(gzip.encode(File(path).readAsBytesSync()));

    final before = await phone.contents();
    final backup = await phone.backups.open(file.path);
    await phone.backups.restore(backup);
    final after = await phone.contents();
    expect(after['quiz_mastery'], isEmpty);
    expect(
      {...after}..remove('quiz_mastery'),
      {...before}..remove('quiz_mastery'),
    );
  });

  test('the date of the last file is kept on the phone', () async {
    final phone = await _phone({});
    expect(phone.backups.lastSavedAt, isNull);
    await phone.backups.markSaved();
    expect(phone.backups.lastSavedAt, _now);
  });
}
