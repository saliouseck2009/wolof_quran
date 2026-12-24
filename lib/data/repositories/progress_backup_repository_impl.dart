import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/reading/local_date.dart';
import '../../domain/entities/backup/progress_backup.dart';
import '../../domain/repositories/progress_backup_repository.dart';
import '../datasources/backup/backup_contents.dart';
import '../datasources/database_helper.dart';
import '../datasources/quiz/quiz_schema.dart';

/// The file is a database of the app with the tables of [BackupContents], a
/// table of its own for the settings, and nothing else, compressed. Its
/// schema version travels with it: a later version of the app brings an old
/// file up to date with the migrations it runs on its own database.
class ProgressBackupRepositoryImpl implements ProgressBackupRepository {
  ProgressBackupRepositoryImpl({
    required Future<Database> Function() database,
    required SharedPreferences settings,
    required Future<Directory> Function() temporary,
    required DatabaseFactory factory,
    required DateTime Function() now,
  }) : _database = database,
       _settings = settings,
       _temporary = temporary,
       _factory = factory,
       _now = now;

  final Future<Database> Function() _database;
  final SharedPreferences _settings;
  final Future<Directory> Function() _temporary;
  final DatabaseFactory _factory;
  final DateTime Function() _now;

  static const String _infoTable = 'backup_info';
  static const String _app = 'coran_wolof';
  static const int _format = 1;
  static const String _savedAtKey = 'progress_backup_saved_at';

  /// Rows read at once: a long use holds many answers.
  static const int _page = 500;

  /// Far above any real progress: another file was chosen.
  static const int _maxBytes = 64 * 1024 * 1024;
  static const int _maxUnpacked = 512 * 1024 * 1024;

  /// Of SQLite files: the text they start with, and where the version of
  /// their schema is.
  static final List<int> _magic = ascii.encode('SQLite format 3');
  static const int _versionOffset = 60;

  Future<Directory> _folder(String name) async {
    final folder = Directory(p.join((await _temporary()).path, name));
    if (await folder.exists()) await folder.delete(recursive: true);
    return folder.create(recursive: true);
  }

  @override
  Future<String> create() async {
    final folder = await _folder('backup_out');
    final now = _now();
    final raw = File(p.join(folder.path, 'backup.db'));
    final copy = await DatabaseHelper.openAt(_factory, raw.path);
    try {
      // In one transaction each: what is written meanwhile waits.
      await (await _database()).transaction(
        (from) => copy.transaction((to) async {
          for (final table in BackupContents.tables) {
            await _copy(table, from, to);
          }
          await to.execute(
            'CREATE TABLE $_infoTable (key TEXT PRIMARY KEY, value TEXT)',
          );
          for (final MapEntry(:key, :value) in {
            'app': _app,
            'format': '$_format',
            'created_at': now.toUtc().toIso8601String(),
            'settings': jsonEncode({
              for (final key in BackupContents.settings.keys)
                key: ?_settings.get(key),
            }),
          }.entries) {
            await to.insert(_infoTable, {'key': key, 'value': value});
          }
        }),
      );
    } finally {
      await copy.close();
    }
    final day = LocalDate.fromDateTime(now).toIso();
    final file = File(p.join(folder.path, 'coran-wolof-$day.backup'));
    await raw.openRead().transform(gzip.encoder).pipe(file.openWrite());
    await raw.delete();
    return file.path;
  }

  Future<void> _copy(
    String table,
    DatabaseExecutor from,
    DatabaseExecutor to,
  ) async {
    for (var offset = 0; ; offset += _page) {
      final rows = await from.query(
        table,
        orderBy: 'rowid',
        limit: _page,
        offset: offset,
      );
      final batch = to.batch();
      for (final row in rows) {
        batch.insert(table, row);
      }
      await batch.commit(noResult: true);
      if (rows.length < _page) return;
    }
  }

  @override
  Future<OpenedBackup> open(String path) async {
    final folder = await _folder('backup_in');
    try {
      final raw = File(p.join(folder.path, 'backup.db'));
      await _unpack(File(path), raw);
      await _checkVersion(raw);
      final db = await DatabaseHelper.openAt(_factory, raw.path);
      try {
        final check = await db.rawQuery('PRAGMA quick_check(1)');
        if (check.single.values.single != 'ok') {
          throw FormatException('Damaged database: $check');
        }
        final info = await _info(db);
        if (info['app'] != _app) throw const FormatException('Another app');
        if (int.parse(info['format']!) > _format) {
          throw const BackupException(BackupError.newer);
        }
        // What the restoration will read, checked before anything is replaced.
        jsonDecode(info['settings']!) as Map<String, dynamic>;
        for (final table in BackupContents.tables) {
          await db.query(table, limit: 1);
        }
        return OpenedBackup(
          path: raw.path,
          createdAt: DateTime.parse(info['created_at']!),
          summary: await _summary(db),
        );
      } finally {
        await db.close();
      }
    } on BackupException {
      await folder.delete(recursive: true);
      rethrow;
      // Whatever the file holds, it is only a file that cannot be read.
      // ignore: avoid_catches_without_on_clauses
    } catch (e) {
      await folder.delete(recursive: true);
      throw BackupException(BackupError.unreadable, e);
    }
  }

  Future<Map<String, String>> _info(DatabaseExecutor db) async => {
    for (final row in await db.query(_infoTable))
      row['key']! as String: row['value']! as String,
  };

  /// The decoder finds a changed byte, but says nothing of a file cut near
  /// its end: the last four bytes hold the size it must have once unpacked.
  Future<void> _unpack(File file, File raw) async {
    final length = await file.length();
    if (length > _maxBytes) throw const FormatException('Too large');
    if (length < 4) throw const FormatException('Too short');
    final end = await file.openRead(length - 4).expand((b) => b).toList();
    final expected = end.reversed.fold(0, (size, byte) => size << 8 | byte);
    final out = raw.openWrite();
    var size = 0;
    try {
      await for (final bytes in file.openRead().transform(gzip.decoder)) {
        size += bytes.length;
        if (size > _maxUnpacked) throw const FormatException('Too large');
        out.add(bytes);
      }
    } finally {
      await out.close();
    }
    if (size != expected) throw FormatException('$size bytes of $expected');
  }

  /// Read from the file itself: opening a database made by a later version
  /// would fail like a damaged one.
  Future<void> _checkVersion(File raw) async {
    final header = await raw
        .openRead(0, _versionOffset + 4)
        .expand((bytes) => bytes)
        .toList();
    if (header.length < _versionOffset + 4 ||
        !Iterable<int>.generate(
          _magic.length,
        ).every((i) => header[i] == _magic[i])) {
      throw const FormatException('Not a database');
    }
    final version = header
        .skip(_versionOffset)
        .fold(0, (value, byte) => value << 8 | byte);
    if (version > DatabaseHelper.schemaVersion) {
      throw const BackupException(BackupError.newer);
    }
    if (version == 0) throw const FormatException('No schema version');
  }

  @override
  Future<void> restore(OpenedBackup backup) async {
    final copy = await DatabaseHelper.openAt(_factory, backup.path);
    final Map<String, dynamic> settings;
    try {
      settings =
          jsonDecode((await _info(copy))['settings']!) as Map<String, dynamic>;
      await (await _database()).transaction((to) async {
        for (final table in BackupContents.tables) {
          await to.delete(table);
          await _copy(table, copy, to);
        }
      });
    } finally {
      await copy.close();
    }
    await _restoreSettings(settings);
    await discard(backup);
  }

  Future<void> _restoreSettings(Map<String, dynamic> saved) async {
    for (final MapEntry(:key, value: type) in BackupContents.settings.entries) {
      await switch ((type, saved[key])) {
        (const (bool), final bool value) => _settings.setBool(key, value),
        (const (int), final int value) => _settings.setInt(key, value),
        (const (double), final num value) => _settings.setDouble(
          key,
          value.toDouble(),
        ),
        (const (String), final String value) => _settings.setString(key, value),
        (const (List<String>), final List<dynamic> value) =>
          _settings.setStringList(key, value.whereType<String>().toList()),
        _ => _settings.remove(key),
      };
    }
  }

  @override
  Future<void> discard(OpenedBackup backup) async {
    final folder = File(backup.path).parent;
    if (await folder.exists()) await folder.delete(recursive: true);
  }

  @override
  Future<ProgressSummary> current() async => _summary(await _database());

  Future<ProgressSummary> _summary(DatabaseExecutor db) async {
    Future<int> count(String table) async =>
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM $table'),
        ) ??
        0;
    Future<int> latest(
      String table,
      String column, {
      String where = '1',
      List<Object?> args = const [],
    }) async =>
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT MAX($column) FROM $table WHERE $where',
            args,
          ),
        ) ??
        0;
    final last = [
      await latest(QuizSchema.answers, 'answered_at'),
      await latest(DatabaseHelper.readingValidationsTable, 'created_at'),
      // A page read without a goal is only in the row of its day.
      await latest(
        DatabaseHelper.readingSessionsTable,
        'ended_at',
        where: 'goal_id = ?',
        args: [DatabaseHelper.freeReadingGoalId],
      ),
      await latest(DatabaseHelper.readingGoalsTable, 'created_at'),
      await latest(DatabaseHelper.bookmarksTable, 'created_at'),
      await latest(QuizSchema.mastery, 'updated_at'),
    ].reduce((a, b) => a > b ? a : b);
    return ProgressSummary(
      lastActivity: last == 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(last),
      goals: await count(DatabaseHelper.readingGoalsTable),
      bookmarks: await count(DatabaseHelper.bookmarksTable),
      answers: await count(QuizSchema.answers),
    );
  }

  @override
  DateTime? get lastSavedAt => switch (_settings.getInt(_savedAtKey)) {
    final at? => DateTime.fromMillisecondsSinceEpoch(at),
    null => null,
  };

  @override
  Future<void> markSaved() =>
      _settings.setInt(_savedAtKey, _now().millisecondsSinceEpoch);
}
