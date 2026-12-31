import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'quiz_audio_download_client.dart';
import 'quiz_schema.dart';

class QuizAudioKey {
  const QuizAudioKey({
    required this.reciterId,
    required this.bitrateKbps,
    required this.surah,
    required this.ayah,
  });

  final String reciterId;
  final int bitrateKbps;
  final int surah;
  final int ayah;

  String get value => '$reciterId:$bitrateKbps:$surah:$ayah';
  String get fileName => '${reciterId}_${bitrateKbps}_${surah}_$ayah.mp3';
}

/// A file of the cache: where it came from, and when.
typedef QuizAudioEntry = ({QuizAudioKey key, String source, DateTime arrived});

class QuizAudioCache {
  QuizAudioCache({
    required this.database,
    required this.directory,
    this.isAllowed,
    DateTime Function() now = DateTime.now,
  }) : _now = now;

  final Database database;
  final Directory directory;

  /// Whether a file may still be heard: see `QuizRecitations`. It is deleted
  /// otherwise.
  final Future<bool> Function(QuizAudioEntry entry)? isAllowed;
  final DateTime Function() _now;

  /// How many times the cache was emptied. A download notes it when it
  /// starts and gives it to [store]: see there.
  int get clearCount => _clearCount;
  int _clearCount = 0;

  Future<File?> find(QuizAudioKey key) async {
    final rows = await database.query(
      QuizSchema.audioCache,
      where: 'cache_key = ?',
      whereArgs: [key.value],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final file = File(p.join(directory.path, key.fileName));
    if (!await _validFile(file, rows.single['bytes'] as int) ||
        !await (isAllowed?.call(_entry(rows.single)) ?? Future.value(true))) {
      await _remove(key, file);
      return null;
    }
    await database.update(
      QuizSchema.audioCache,
      {'last_used_at': _now().millisecondsSinceEpoch},
      where: 'cache_key = ?',
      whereArgs: [key.value],
    );
    return file;
  }

  static QuizAudioEntry _entry(Map<String, Object?> row) => (
    key: QuizAudioKey(
      reciterId: row['reciter_id'] as String,
      bitrateKbps: row['bitrate_kbps'] as int,
      surah: row['surah'] as int,
      ayah: row['ayah'] as int,
    ),
    source: row['source'] as String,
    arrived: DateTime.fromMillisecondsSinceEpoch(row['verified_at'] as int),
  );

  Future<bool> isEmpty() async =>
      (await database.query(QuizSchema.audioCache, limit: 1)).isEmpty;

  /// Deletes what [isAllowed] refuses, and returns it.
  Future<List<QuizAudioEntry>> sweep() async {
    final removed = <QuizAudioEntry>[];
    for (final row in await database.query(QuizSchema.audioCache)) {
      final entry = _entry(row);
      if (await (isAllowed?.call(entry) ?? Future.value(true))) continue;
      // It may have come again while the server was asked.
      final deleted = await database.delete(
        QuizSchema.audioCache,
        where: 'cache_key = ? AND verified_at = ?',
        whereArgs: [entry.key.value, row['verified_at']],
      );
      if (deleted == 0) continue;
      await _remove(
        entry.key,
        File(p.join(directory.path, entry.key.fileName)),
      );
      removed.add(entry);
    }
    return removed;
  }

  /// [source] is the address of the file. [clearCount] is the one of when
  /// its download started: a file asked for before the cache was emptied is
  /// refused, with a [StateError].
  Future<File> store(
    QuizAudioKey key,
    QuizAudioDownload download, {
    required String source,
    int? clearCount,
  }) async {
    final startedAt = clearCount ?? _clearCount;
    if (startedAt != _clearCount) throw StateError('Cache emptied since');
    final declared = download.declaredLength;
    final bytes = download.bytes;
    final contentType = download.contentType?.toLowerCase();
    if (contentType == null ||
        !contentType.startsWith('audio/') ||
        bytes.isEmpty ||
        !_hasMp3Header(bytes) ||
        declared == null ||
        declared != bytes.length) {
      throw const FormatException('Invalid audio file');
    }
    await directory.create(recursive: true);
    final file = File(p.join(directory.path, key.fileName));
    final temp = File('${file.path}.part');
    try {
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(file.path);
      final now = _now().millisecondsSinceEpoch;
      await database.insert(QuizSchema.audioCache, {
        'cache_key': key.value,
        'reciter_id': key.reciterId,
        'bitrate_kbps': key.bitrateKbps,
        'surah': key.surah,
        'ayah': key.ayah,
        'relative_path': key.fileName,
        'bytes': bytes.length,
        'source': source,
        'verified_at': now,
        'last_used_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      if (startedAt != _clearCount) {
        await _remove(key, file);
        throw StateError('Cache emptied since');
      }
      return file;
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  }

  Future<int> usedBytes() async {
    final rows = await database.rawQuery(
      'SELECT COALESCE(SUM(bytes), 0) AS total FROM ${QuizSchema.audioCache}',
    );
    return rows.single['total'] as int;
  }

  /// Bytes of every cached verse of [reciterId] at [bitrateKbps], by
  /// `surah:ayah`, as recorded when it was verified.
  Future<Map<String, int>> entries({
    required String reciterId,
    required int bitrateKbps,
  }) async {
    final rows = await database.query(
      QuizSchema.audioCache,
      columns: ['surah', 'ayah', 'bytes'],
      where: 'reciter_id = ? AND bitrate_kbps = ?',
      whereArgs: [reciterId, bitrateKbps],
    );
    return {
      for (final row in rows)
        '${row['surah']}:${row['ayah']}': row['bytes'] as int,
    };
  }

  /// Empties the cache. The verses on their way do not come back.
  Future<void> clear() async {
    _clearCount++;
    await database.delete(QuizSchema.audioDownloadQueue);
    await database.delete(QuizSchema.audioCache);
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  Future<void> _remove(QuizAudioKey key, File file) async {
    await database.delete(
      QuizSchema.audioCache,
      where: 'cache_key = ?',
      whereArgs: [key.value],
    );
    if (await file.exists()) await file.delete();
  }

  Future<bool> _validFile(File file, int expectedBytes) async {
    if (!await file.exists()) return false;
    if (await file.length() != expectedBytes) return false;
    final header = await file.openRead(0, 3).expand((bytes) => bytes).toList();
    return _hasMp3Header(header);
  }

  bool _hasMp3Header(List<int> bytes) =>
      bytes.length >= 3 &&
      ((bytes[0] == 0x49 && bytes[1] == 0x44 && bytes[2] == 0x33) ||
          (bytes[0] == 0xff && (bytes[1] & 0xe0) == 0xe0));
}
