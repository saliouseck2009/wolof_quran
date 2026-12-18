import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_cache.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_client.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_queue.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_audio_storage_repository_impl.dart';

import '../../../support/quiz/test_database.dart';
import '../../datasources/quiz/quiz_audio_download_queue_test.dart'
    show FakeNetwork;

QuizAudioKey verse(int surah, int ayah) => QuizAudioKey(
  reciterId: 'basfar',
  bitrateKbps: 32,
  surah: surah,
  ayah: ayah,
);

const mp3 = QuizAudioDownload(
  bytes: [0xff, 0xfb, 0x90, 0x64],
  contentType: 'audio/mpeg',
  declaredLength: 4,
);

void main() {
  late TestDatabase database;
  late Directory directory;
  late QuizAudioCache cache;
  late FakeNetwork network;
  late QuizAudioDownloadQueue queue;
  late QuizAudioStorageRepositoryImpl storage;

  setUp(() async {
    database = await TestDatabase.open();
    directory = await Directory.systemTemp.createTemp('quiz_audio_storage');
    cache = QuizAudioCache(database: database.db, directory: directory);
    network = FakeNetwork()..value = [ConnectivityResult.mobile];
    queue = QuizAudioDownloadQueue(
      database: database.db,
      network: network,
      downloadVerse: (_) async => false,
    );
    storage = QuizAudioStorageRepositoryImpl(
      cache: cache,
      queue: queue,
      lots: QuizAudioLotRefs.devineLots({
        'lots': [
          {
            'id': 'devine-facile',
            'refs': ['1:1', '1:2'],
            'octets_mp3_32': 8,
          },
          {
            'id': 'devine-moyen',
            'refs': ['2:1', '2:2'],
            'octets_mp3_32': 8,
          },
          {
            'id': 'juz-30',
            'refs': ['78:1'],
            'octets_mp3_32': 4,
          },
        ],
      }),
      expectedBytes: const {'1:1': 4, '1:2': 4, '2:1': 4, '2:2': 4},
      reciterId: 'basfar',
      bitrateKbps: 32,
    );
  });

  tearDown(() async {
    await queue.dispose();
    await network.dispose();
    await database.dispose();
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  Future<void> store(int surah, int ayah) =>
      cache.store(verse(surah, ayah), mp3, source: 'islamic_network');

  test(
    'lots: done, waiting for Wi-Fi, not started; juz lots ignored',
    () async {
      await store(1, 1);
      await store(1, 2);
      await store(2, 1);
      await queue.enqueue(
        key: verse(2, 2),
        groupId: 'moyen',
        purpose: 'level',
        priority: 10,
        wifiOnly: true,
      );

      final state = await storage.state();
      expect(state.usedBytes, 12);
      expect(state.lots.map((lot) => lot.level), ['facile', 'moyen']);
      final facile = state.lots.first;
      expect(facile.complete, isTrue);
      expect(facile.totalBytes, 8);
      final moyen = state.lots.last;
      expect(moyen.complete, isFalse);
      expect(moyen.cachedBytes, 4);
      expect(moyen.pending, isTrue);
      expect(moyen.waitingWifi, isTrue);

      network.value = [ConnectivityResult.wifi];
      expect((await storage.state()).lots.last.waitingWifi, isFalse);
    },
  );

  test('« Seulement en Wi-Fi » off lets queued lots use mobile data', () async {
    await queue.enqueue(
      key: verse(2, 2),
      groupId: 'moyen',
      purpose: 'level',
      priority: 10,
      wifiOnly: true,
    );
    await queue.enqueue(
      key: verse(1, 1),
      groupId: 'series-1',
      purpose: 'series',
      priority: 100,
      wifiOnly: false,
    );
    await storage.setWifiOnly(false);
    var rows = await database.db.query(QuizSchema.audioDownloadQueue);
    expect(rows.map((row) => row['wifi_only']), everyElement(0));
    expect((await storage.state()).lots.last.waitingWifi, isFalse);

    await storage.setWifiOnly(true);
    rows = await database.db.query(
      QuizSchema.audioDownloadQueue,
      where: 'purpose = ?',
      whereArgs: ['series'],
    );
    expect(rows.single['wifi_only'], 0);
  });

  test('« Garder les versets écoutés » off keeps only the lots', () async {
    await store(1, 1);
    await store(36, 1);
    final outside = File('${directory.path}/${verse(36, 1).fileName}');
    expect(await outside.exists(), isTrue);

    expect(await storage.removeListenedVerses(), 1);
    expect(await outside.exists(), isFalse);
    expect(await cache.usedBytes(), 4);
    expect(await cache.find(verse(1, 1)), isNotNull);
  });

  test('« Vider le cache audio » removes files and queued work', () async {
    await store(1, 1);
    await queue.enqueue(
      key: verse(1, 2),
      groupId: 'facile',
      purpose: 'level',
      priority: 10,
      wifiOnly: true,
    );
    await storage.clear();
    final state = await storage.state();
    expect(state.usedBytes, 0);
    expect(state.lots.first.cachedVerses, 0);
    expect(state.lots.first.pending, isFalse);
  });
}
