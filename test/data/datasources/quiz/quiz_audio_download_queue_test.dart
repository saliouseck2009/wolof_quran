import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_cache.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_queue.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';

import '../../../support/quiz/test_database.dart';

const key = QuizAudioKey(
  reciterId: 'husary',
  bitrateKbps: 64,
  surah: 1,
  ayah: 1,
);

class FakeNetwork implements QuizNetworkStatus {
  List<ConnectivityResult> value = [ConnectivityResult.none];
  final controller = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> current() async => value;

  @override
  Stream<List<ConnectivityResult>> get changes => controller.stream;

  void change(List<ConnectivityResult> next) {
    value = next;
    controller.add(next);
  }

  Future<void> dispose() => controller.close();
}

void main() {
  test('a verse asked for again since the queue was emptied is not put off by '
      'the former download', () async {
    final db = await TestDatabase.open();
    final network = FakeNetwork()..value = [ConnectivityResult.wifi];
    final former = Completer<bool>();
    final started = Completer<void>();
    var calls = 0;
    final queue = QuizAudioDownloadQueue(
      database: db.db,
      network: network,
      downloadVerse: (_) {
        if (++calls > 1) return Future.value(true);
        started.complete();
        return former.future;
      },
    );
    addTearDown(() async {
      await queue.dispose();
      await db.dispose();
      await network.dispose();
    });
    Future<void> ask() => queue.enqueue(
      key: key,
      groupId: 'one',
      purpose: 'series',
      priority: 1,
      wifiOnly: false,
    );
    await ask();
    final running = queue.runReady();
    await started.future;
    await db.db.delete(QuizSchema.audioDownloadQueue);
    await ask();
    former.complete(false);
    await running;

    expect(calls, 2);
    expect(await db.db.query(QuizSchema.audioDownloadQueue), isEmpty);
  });

  test('restarts running work after a new launch', () async {
    final db = await TestDatabase.open();
    final network = FakeNetwork();
    addTearDown(() async {
      await db.dispose();
      await network.dispose();
    });
    var calls = 0;
    final queue = QuizAudioDownloadQueue(
      database: db.db,
      network: network,
      downloadVerse: (_) async {
        calls++;
        return true;
      },
    );
    await queue.enqueue(
      key: key,
      groupId: 'series-1',
      purpose: 'series',
      priority: 10,
      wifiOnly: false,
    );
    await db.db.update(QuizSchema.audioDownloadQueue, {'state': 'running'});
    network.value = [ConnectivityResult.wifi];
    await queue.start();
    expect(calls, 1);
    expect(await db.db.query(QuizSchema.audioDownloadQueue), isEmpty);
    await queue.dispose();
  });

  test('waits for Wi-Fi but allows mobile for a first series', () async {
    final db = await TestDatabase.open();
    final network = FakeNetwork()..value = [ConnectivityResult.mobile];
    addTearDown(() async {
      await db.dispose();
      await network.dispose();
    });
    final downloaded = <String>[];
    final queue = QuizAudioDownloadQueue(
      database: db.db,
      network: network,
      downloadVerse: (item) async {
        downloaded.add(item.value);
        return true;
      },
    );
    await queue.enqueue(
      key: key,
      groupId: 'level-1',
      purpose: 'level',
      priority: 1,
      wifiOnly: true,
    );
    await queue.enqueue(
      key: key,
      groupId: 'series-1',
      purpose: 'series',
      priority: 10,
      wifiOnly: false,
    );
    await queue.start();
    expect(downloaded, [key.value]);
    expect(await db.db.query(QuizSchema.audioDownloadQueue), hasLength(1));

    network.change([ConnectivityResult.wifi]);
    await queue.runReady();
    expect(downloaded, [key.value, key.value]);
    expect(await db.db.query(QuizSchema.audioDownloadQueue), isEmpty);
    await queue.dispose();
  });

  test('keeps failed work with a later retry, at most three tries', () async {
    final db = await TestDatabase.open();
    final network = FakeNetwork()..value = [ConnectivityResult.wifi];
    addTearDown(() async {
      await db.dispose();
      await network.dispose();
    });
    var now = DateTime.utc(2026, 12, 17);
    var calls = 0;
    final queue = QuizAudioDownloadQueue(
      database: db.db,
      network: network,
      now: () => now,
      downloadVerse: (_) async {
        calls++;
        return false;
      },
    );
    await queue.enqueue(
      key: key,
      groupId: 'series-1',
      purpose: 'series',
      priority: 10,
      wifiOnly: false,
    );
    await queue.start();
    expect(calls, 1);
    expect(
      (await db.db.query(QuizSchema.audioDownloadQueue)).single['state'],
      'waiting',
    );
    now = now.add(const Duration(minutes: 10));
    await queue.runReady();
    now = now.add(const Duration(minutes: 10));
    await queue.runReady();
    expect(calls, 3);
    expect(
      (await db.db.query(QuizSchema.audioDownloadQueue)).single['state'],
      'failed',
    );
    await queue.dispose();
  });

  test('airplane mode: nothing is fetched, work resumes with the '
      'network', () async {
    final db = await TestDatabase.open();
    final network = FakeNetwork();
    addTearDown(() async {
      await db.dispose();
      await network.dispose();
    });
    final downloaded = <String>[];
    final queue = QuizAudioDownloadQueue(
      database: db.db,
      network: network,
      downloadVerse: (item) async {
        downloaded.add(item.value);
        return true;
      },
    );
    await queue.start();
    await queue.enqueue(
      key: key,
      groupId: 'series-1',
      purpose: 'series',
      priority: 100,
      wifiOnly: false,
    );
    await queue.runReady();
    expect(downloaded, isEmpty);
    final row = (await db.db.query(QuizSchema.audioDownloadQueue)).single;
    expect(row['state'], 'queued');
    expect(row['attempts'], 0, reason: 'no try is spent offline');

    network.change([ConnectivityResult.mobile]);
    await Future<void>.delayed(Duration.zero);
    await queue.runReady();
    expect(downloaded, [key.value]);
    expect(await db.db.query(QuizSchema.audioDownloadQueue), isEmpty);
    await queue.dispose();
  });

  test('a verse that failed is tried again on its own', () async {
    final db = await TestDatabase.open();
    final network = FakeNetwork()..value = [ConnectivityResult.wifi];
    addTearDown(() async {
      await db.dispose();
      await network.dispose();
    });
    // The clock jumps the 30 s of the first wait.
    var now = DateTime(2026, 12, 22);
    var calls = 0;
    final queue = QuizAudioDownloadQueue(
      database: db.db,
      network: network,
      now: () => now,
      downloadVerse: (_) async => ++calls > 1,
    );
    await queue.start();
    await db.db.insert(QuizSchema.audioDownloadQueue, {
      'id': 'x',
      'cache_key': key.value,
      'group_id': 'juz-01',
      'purpose': 'juz',
      'priority': 20,
      'wifi_only': 1,
      'state': 'waiting',
      'attempts': 1,
      'next_attempt_at': now.millisecondsSinceEpoch + 100,
      'created_at': 0,
      'updated_at': 0,
    });
    calls = 1;
    await queue.runReady();
    expect(calls, 1, reason: 'not yet');
    now = now.add(const Duration(minutes: 1));
    // The timer is real: wait for its effect, not for a fixed time.
    final limit = Stopwatch()..start();
    while ((await db.db.query(QuizSchema.audioDownloadQueue)).isNotEmpty &&
        limit.elapsed < const Duration(seconds: 10)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    expect(calls, 2);
    expect(await db.db.query(QuizSchema.audioDownloadQueue), isEmpty);
    await queue.dispose();
  });
}
