import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_cache.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_client.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_queue.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_audio_storage_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_audio_storage.dart';

import '../../../support/quiz/fake_quiz_settings.dart';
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

  group('juz', () {
    late FakeQuizSettingsRepository settings;
    late List<String> asked;
    late bool serverUp;
    late QuizAudioDownloadQueue juzQueue;
    late QuizAudioStorageRepositoryImpl juzStorage;

    setUp(() {
      settings = FakeQuizSettingsRepository();
      asked = [];
      serverUp = true;
      juzQueue = QuizAudioDownloadQueue(
        database: database.db,
        network: network,
        downloadVerse: (key) async {
          asked.add('${key.surah}:${key.ayah}');
          if (!serverUp) return false;
          await store(key.surah, key.ayah);
          return true;
        },
        pauseBetweenGroups: (_) async {},
      );
      final pack = {
        'lots': [
          {
            'id': 'devine-facile',
            'refs': ['78:1'],
            'octets_mp3_32': 4,
          },
          {
            'id': 'juz-30',
            'refs': ['78:1', '78:2', '78:3', '78:4', '78:5', '78:6'],
            'octets_mp3_32': 24,
          },
          {
            'id': 'juz-02',
            'refs': ['2:142', '2:143'],
            'octets_mp3_32': 8,
          },
        ],
      };
      juzStorage = QuizAudioStorageRepositoryImpl(
        cache: cache,
        queue: juzQueue,
        lots: QuizAudioLotRefs.devineLots(pack),
        juz: QuizAudioLotRefs.juzLots(pack),
        settings: settings,
        expectedBytes: const {},
        reciterId: 'basfar',
        bitrateKbps: 32,
      );
    });
    tearDown(() => juzQueue.dispose());

    Future<QuizAudioLot> lot(int juz) async =>
        (await juzStorage.state()).juzLot(juz)!;

    test('nothing is queued until the user asks', () async {
      await juzQueue.start();
      expect(await database.db.query(QuizSchema.audioDownloadQueue), isEmpty);
      final state = await juzStorage.state();
      expect(state.juz.map((lot) => lot.juz), [2, 30]);
      expect(state.juz.every((lot) => !lot.pending && !lot.requested), isTrue);
      expect(state.online, isTrue);
      expect(state.wifi, isFalse);
    });

    test('waits for Wi-Fi, skips the verses already here, then plays '
        'without network', () async {
      await store(78, 1);
      await juzQueue.start();
      await juzStorage.downloadJuz(30, wifiOnly: true);
      await juzQueue.runReady();
      expect(asked, isEmpty);
      expect((await lot(30)).waitingWifi, isTrue);
      expect((await lot(30)).requested, isTrue);

      network.change([ConnectivityResult.wifi]);
      await Future<void>.delayed(Duration.zero);
      await juzQueue.runReady();
      expect(asked..sort(), ['78:2', '78:3', '78:4', '78:5', '78:6']);
      expect((await lot(30)).complete, isTrue);
      expect((await lot(30)).pending, isFalse);
      expect((await lot(2)).cachedVerses, 0);

      network.value = [ConnectivityResult.none];
      for (var ayah = 1; ayah <= 6; ayah++) {
        expect(await cache.find(verse(78, ayah)), isNotNull);
      }
    });

    test('taken up again after the app is closed', () async {
      await juzStorage.downloadJuz(30, wifiOnly: true);
      await database.db.update(QuizSchema.audioDownloadQueue, {
        'state': 'running',
      }, where: "cache_key LIKE '%:78:2'");
      network.value = [ConnectivityResult.wifi];
      // A new launch.
      await juzQueue.start();
      expect((await lot(30)).complete, isTrue);
    });

    test('server down: to be resumed, and asked again on demand', () async {
      serverUp = false;
      network.value = [ConnectivityResult.wifi];
      await juzStorage.downloadJuz(2, wifiOnly: true);
      await database.db.update(QuizSchema.audioDownloadQueue, {'attempts': 2});
      await juzQueue.runReady();
      expect((await lot(2)).pending, isFalse);
      expect((await lot(2)).requested, isTrue);
      expect((await lot(2)).complete, isFalse);

      serverUp = true;
      await juzStorage.downloadJuz(2, wifiOnly: true);
      await juzQueue.runReady();
      expect((await lot(2)).complete, isTrue);
    });

    test('« Seulement en Wi-Fi » off applies to the juz too', () async {
      await juzStorage.downloadJuz(2, wifiOnly: true);
      await juzStorage.setWifiOnly(false);
      await juzQueue.runReady();
      expect((await lot(2)).complete, isTrue);
    });

    test('« Garder » off keeps the juz downloaded on purpose', () async {
      network.value = [ConnectivityResult.wifi];
      await juzStorage.downloadJuz(2, wifiOnly: true);
      await juzQueue.runReady();
      await store(78, 1); // Devine
      await store(78, 5); // only listened to
      expect(await juzStorage.removeListenedVerses(), 1);
      expect((await lot(2)).complete, isTrue);
      expect(await cache.find(verse(78, 1)), isNotNull);
      expect(await cache.find(verse(78, 5)), isNull);
    });

    test('« Vider » forgets the juz and its queued verses', () async {
      await juzStorage.downloadJuz(30, wifiOnly: true);
      await juzStorage.clear();
      expect((await lot(30)).pending, isFalse);
      expect((await lot(30)).requested, isFalse);
      expect(settings.value.downloadedJuz, isEmpty);
    });
  });

  test('the minutes announced: verses count more than bytes', () {
    const juz30 = QuizAudioLot(
      level: 'juz-30',
      verseCount: 564,
      cachedVerses: 0,
      totalBytes: 14953728,
      cachedBytes: 0,
    );
    const juz28 = QuizAudioLot(
      level: 'juz-28',
      verseCount: 137,
      cachedVerses: 0,
      totalBytes: 15100000,
      cachedBytes: 0,
    );
    expect(juz30.downloadMinutes, greaterThan(juz28.downloadMinutes));
  });
}
