import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_cache.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_client.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';

import '../../../support/quiz/test_database.dart';

const key = QuizAudioKey(
  reciterId: 'basfar',
  bitrateKbps: 32,
  surah: 1,
  ayah: 1,
);

QuizAudioDownload audio({
  List<int> bytes = const [0xff, 0xfb, 0x90, 0x64],
  String? type = 'audio/mpeg',
  int? length = 4,
}) =>
    QuizAudioDownload(bytes: bytes, contentType: type, declaredLength: length);

void main() {
  late TestDatabase database;
  late Directory directory;
  late QuizAudioCache cache;

  setUp(() async {
    database = await TestDatabase.open();
    directory = await Directory.systemTemp.createTemp('quiz_audio_cache');
    cache = QuizAudioCache(database: database.db, directory: directory);
  });

  tearDown(() async {
    await database.dispose();
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test('stores a valid file atomically and counts its bytes', () async {
    final file = await cache.store(
      key,
      audio(),
      source: 'everyayah',
      expectedBytes: 4,
    );
    expect(await file.exists(), true);
    expect(await File('${file.path}.part').exists(), false);
    expect(await cache.find(key, expectedBytes: 4), isNotNull);
    expect(await cache.usedBytes(), 4);
    await cache.clear();
    expect(await cache.usedBytes(), 0);
    expect(await file.exists(), false);
  });

  test('rejects truncated, HTML and wrong-size downloads', () async {
    for (final bad in [
      audio(bytes: [0xff, 0xfb]),
      audio(bytes: [60, 104, 116, 109], type: 'text/html'),
      audio(bytes: [0xff, 0xfb, 0x90, 0x64, 0]),
    ]) {
      await expectLater(
        cache.store(key, bad, source: 'everyayah', expectedBytes: 4),
        throwsFormatException,
      );
    }
    expect(await database.db.query(QuizSchema.audioCache), isEmpty);
  });

  test('fallback requires the server length', () async {
    await expectLater(
      cache.store(key, audio(length: null), source: 'islamic_network'),
      throwsFormatException,
    );
    await expectLater(
      cache.store(key, audio(length: 5), source: 'islamic_network'),
      throwsFormatException,
    );
  });

  test('deletes an invalid cached file and its index row', () async {
    final file = await cache.store(
      key,
      audio(),
      source: 'everyayah',
      expectedBytes: 4,
    );
    await file.writeAsBytes([0xff]);
    expect(await cache.find(key, expectedBytes: 4), isNull);
    expect(await file.exists(), false);
    expect(await database.db.query(QuizSchema.audioCache), isEmpty);
    expect(
      await cache.store(key, audio(), source: 'everyayah', expectedBytes: 4),
      isA<File>(),
    );
  });
}
