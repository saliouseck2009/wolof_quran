import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_cache.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_client.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';

import '../../../support/quiz/test_database.dart';

const key = QuizAudioKey(
  reciterId: 'husary',
  bitrateKbps: 64,
  surah: 1,
  ayah: 1,
);

const url = 'https://mirrors.quranicaudio.com/everyayah/x/001001.mp3';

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
    final file = await cache.store(key, audio(), source: url);
    expect(await file.exists(), true);
    expect(await File('${file.path}.part').exists(), false);
    expect(await cache.find(key), isNotNull);
    expect(await cache.usedBytes(), 4);
    await cache.clear();
    expect(await cache.usedBytes(), 0);
    expect(await file.exists(), false);
  });

  test('a file asked for before the cache was emptied is refused', () async {
    final clearCount = cache.clearCount;
    await cache.clear();

    await expectLater(
      cache.store(key, audio(), source: url, clearCount: clearCount),
      throwsStateError,
    );
    expect(await cache.isEmpty(), isTrue);
    expect(await directory.exists(), isFalse);

    // Asked for since: kept.
    await cache.store(key, audio(), source: url, clearCount: cache.clearCount);
    expect(await cache.find(key), isNotNull);
  });

  test('rejects truncated, HTML and wrong-size downloads', () async {
    for (final bad in [
      audio(bytes: [0xff, 0xfb]),
      audio(bytes: [60, 104, 116, 109], type: 'text/html'),
      audio(bytes: [0xff, 0xfb, 0x90, 0x64, 0]),
    ]) {
      await expectLater(
        cache.store(key, bad, source: url),
        throwsFormatException,
      );
    }
    expect(await database.db.query(QuizSchema.audioCache), isEmpty);
  });

  test('requires the length the server announces', () async {
    await expectLater(
      cache.store(key, audio(length: null), source: url),
      throwsFormatException,
    );
    await expectLater(
      cache.store(key, audio(length: 5), source: url),
      throwsFormatException,
    );
  });

  test('deletes an invalid cached file and its index row', () async {
    final file = await cache.store(key, audio(), source: url);
    await file.writeAsBytes([0xff]);
    expect(await cache.find(key), isNull);
    expect(await file.exists(), false);
    expect(await database.db.query(QuizSchema.audioCache), isEmpty);
    expect(await cache.store(key, audio(), source: url), isA<File>());
  });
}
