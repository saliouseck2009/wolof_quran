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

class QuizAudioCache {
  QuizAudioCache({required this.database, required this.directory});

  final Database database;
  final Directory directory;

  Future<File?> find(QuizAudioKey key, {int? expectedBytes}) async {
    final rows = await database.query(
      QuizSchema.audioCache,
      where: 'cache_key = ?',
      whereArgs: [key.value],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final file = File(p.join(directory.path, key.fileName));
    final storedBytes = rows.single['bytes'] as int;
    final source = rows.single['source'] as String;
    final validLength = source == 'everyayah'
        ? (expectedBytes ?? storedBytes)
        : storedBytes;
    if (!await _validFile(file, validLength)) {
      await _remove(key, file);
      return null;
    }
    await database.update(
      QuizSchema.audioCache,
      {'last_used_at': DateTime.now().millisecondsSinceEpoch},
      where: 'cache_key = ?',
      whereArgs: [key.value],
    );
    return file;
  }

  Future<File> store(
    QuizAudioKey key,
    QuizAudioDownload download, {
    required String source,
    int? expectedBytes,
  }) async {
    final declared = download.declaredLength;
    final bytes = download.bytes;
    final contentType = download.contentType?.toLowerCase();
    if (contentType == null ||
        !contentType.startsWith('audio/') ||
        bytes.isEmpty ||
        !_hasMp3Header(bytes) ||
        (expectedBytes != null && bytes.length != expectedBytes) ||
        (source == 'islamic_network' &&
            (declared == null || declared != bytes.length))) {
      throw const FormatException('Invalid audio file');
    }
    await directory.create(recursive: true);
    final file = File(p.join(directory.path, key.fileName));
    final temp = File('${file.path}.part');
    try {
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(file.path);
      final now = DateTime.now().millisecondsSinceEpoch;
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

  /// Deletes the cached verses of [reciterId] at [bitrateKbps] that are
  /// not in [keep] (`surah:ayah`).
  Future<int> removeExcept(
    Set<String> keep, {
    required String reciterId,
    required int bitrateKbps,
  }) async {
    final cached = await entries(
      reciterId: reciterId,
      bitrateKbps: bitrateKbps,
    );
    var removed = 0;
    for (final ref in cached.keys) {
      if (keep.contains(ref)) continue;
      final parts = ref.split(':');
      final key = QuizAudioKey(
        reciterId: reciterId,
        bitrateKbps: bitrateKbps,
        surah: int.parse(parts[0]),
        ayah: int.parse(parts[1]),
      );
      await _remove(key, File(p.join(directory.path, key.fileName)));
      removed++;
    }
    return removed;
  }

  Future<void> clear() async {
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
