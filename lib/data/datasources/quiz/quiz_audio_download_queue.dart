import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:sqflite/sqflite.dart';

import 'quiz_audio_cache.dart';
import 'quiz_schema.dart';

abstract class QuizNetworkStatus {
  Future<List<ConnectivityResult>> current();
  Stream<List<ConnectivityResult>> get changes;
}

class DeviceQuizNetworkStatus implements QuizNetworkStatus {
  DeviceQuizNetworkStatus(this.connectivity);
  final Connectivity connectivity;

  @override
  Future<List<ConnectivityResult>> current() =>
      connectivity.checkConnectivity();

  @override
  Stream<List<ConnectivityResult>> get changes =>
      connectivity.onConnectivityChanged;
}

class QuizAudioDownloadQueue {
  QuizAudioDownloadQueue({
    required this.database,
    required this.network,
    required this.downloadVerse,
    DateTime Function()? now,
    Future<void> Function(Duration)? pauseBetweenGroups,
  }) : _now = now ?? DateTime.now,
       _pauseBetweenGroups = pauseBetweenGroups ?? Future.delayed;

  final Database database;
  final QuizNetworkStatus network;
  final Future<bool> Function(QuizAudioKey) downloadVerse;
  final DateTime Function() _now;
  final Future<void> Function(Duration) _pauseBetweenGroups;
  StreamSubscription<List<ConnectivityResult>>? _networkSubscription;
  Future<void>? _running;
  Timer? _retry;

  Future<void> start() async {
    await database.update(QuizSchema.audioDownloadQueue, {
      'state': 'queued',
    }, where: "state = 'running'");
    _networkSubscription ??= network.changes.listen((_) {
      unawaited(runReady());
    });
    await runReady();
  }

  Future<void> enqueue({
    required QuizAudioKey key,
    required String groupId,
    required String purpose,
    required int priority,
    required bool wifiOnly,
  }) async {
    final now = _now().millisecondsSinceEpoch;
    await database.insert(QuizSchema.audioDownloadQueue, {
      'id': '${key.value}:$purpose:$groupId',
      'cache_key': key.value,
      'group_id': groupId,
      'purpose': purpose,
      'priority': priority,
      'wifi_only': wifiOnly ? 1 : 0,
      'state': 'queued',
      'attempts': 0,
      'created_at': now,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    if (_networkSubscription != null) unawaited(runReady());
  }

  /// Queues many verses at once (a juz): the ones already queued in
  /// [groupId] stay, the failed ones start over.
  Future<void> enqueueGroup({
    required Iterable<QuizAudioKey> keys,
    required String groupId,
    required String purpose,
    required int priority,
    required bool wifiOnly,
  }) async {
    final now = _now().millisecondsSinceEpoch;
    final batch = database.batch();
    for (final key in keys) {
      batch.insert(QuizSchema.audioDownloadQueue, {
        'id': '${key.value}:$purpose:$groupId',
        'cache_key': key.value,
        'group_id': groupId,
        'purpose': purpose,
        'priority': priority,
        'wifi_only': wifiOnly ? 1 : 0,
        'state': 'queued',
        'attempts': 0,
        'created_at': now,
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    batch.update(
      QuizSchema.audioDownloadQueue,
      {
        'state': 'queued',
        'attempts': 0,
        'next_attempt_at': null,
        'wifi_only': wifiOnly ? 1 : 0,
        'updated_at': now,
      },
      where: "group_id = ? AND purpose = ? AND state != 'running'",
      whereArgs: [groupId, purpose],
    );
    await batch.commit(noResult: true);
    if (_networkSubscription != null) unawaited(runReady());
  }

  /// Applies « Seulement en Wi-Fi » to the queued work of [purpose]. The
  /// excerpts of the series being played keep the mobile network.
  Future<void> setWifiOnly(bool wifiOnly, {String purpose = 'level'}) async {
    await database.update(
      QuizSchema.audioDownloadQueue,
      {
        'wifi_only': wifiOnly ? 1 : 0,
        'updated_at': _now().millisecondsSinceEpoch,
      },
      where: "purpose = ? AND state != 'failed'",
      whereArgs: [purpose],
    );
    if (_networkSubscription != null) unawaited(runReady());
  }

  /// Groups of [purpose] with work left, and whether all of it waits for
  /// Wi-Fi.
  Future<Map<String, bool>> pendingGroups({String purpose = 'level'}) async {
    final rows = await database.rawQuery(
      'SELECT group_id, MIN(wifi_only) AS wifi_only '
      'FROM ${QuizSchema.audioDownloadQueue} '
      "WHERE purpose = ? AND state != 'failed' GROUP BY group_id",
      [purpose],
    );
    return {
      for (final row in rows)
        row['group_id'] as String: (row['wifi_only'] as int) == 1,
    };
  }

  /// True when the device has any network.
  Future<bool> isOnline() async => (await network.current()).any(
    (result) => result != ConnectivityResult.none,
  );

  /// True when the device has Wi-Fi (or a wired network).
  Future<bool> hasWifi() async {
    final connection = await network.current();
    return connection.contains(ConnectivityResult.wifi) ||
        connection.contains(ConnectivityResult.ethernet);
  }

  Future<void> runReady() => _running ??= _drain().whenComplete(() {
    _running = null;
  });

  Future<void> _drain() async {
    while (true) {
      final connection = await network.current();
      final hasWifi =
          connection.contains(ConnectivityResult.wifi) ||
          connection.contains(ConnectivityResult.ethernet);
      final online = connection.any(
        (result) => result != ConnectivityResult.none,
      );
      if (!online) return;
      final now = _now().millisecondsSinceEpoch;
      final rows = await database.query(
        QuizSchema.audioDownloadQueue,
        where:
            "state IN ('queued', 'waiting') AND "
            '(next_attempt_at IS NULL OR next_attempt_at <= ?) AND '
            '(wifi_only = 0 OR ? = 1)',
        whereArgs: [now, hasWifi ? 1 : 0],
        orderBy: 'priority DESC, created_at ASC',
        limit: 4,
      );
      if (rows.isEmpty) return _scheduleRetry(now);
      await Future.wait(rows.map(_process));
      if (rows.every((row) => row['purpose'] != 'series')) {
        await _pauseBetweenGroups(const Duration(milliseconds: 500));
      }
    }
  }

  /// Comes back for the verses that failed, without waiting for the next
  /// launch or change of network.
  Future<void> _scheduleRetry(int now) async {
    if (_networkSubscription == null) return;
    final rows = await database.rawQuery(
      'SELECT MIN(next_attempt_at) AS next '
      'FROM ${QuizSchema.audioDownloadQueue} '
      "WHERE state = 'waiting' AND next_attempt_at > ?",
      [now],
    );
    final next = rows.single['next'] as int?;
    _retry?.cancel();
    _retry = next == null
        ? null
        : Timer(
            Duration(milliseconds: next - now + 100),
            () => unawaited(runReady()),
          );
  }

  Future<void> _process(Map<String, Object?> row) async {
    final id = row['id'] as String;
    final now = _now().millisecondsSinceEpoch;
    await database.update(
      QuizSchema.audioDownloadQueue,
      {'state': 'running', 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
    final parts = (row['cache_key'] as String).split(':');
    final key = QuizAudioKey(
      reciterId: parts[0],
      bitrateKbps: int.parse(parts[1]),
      surah: int.parse(parts[2]),
      ayah: int.parse(parts[3]),
    );
    var success = false;
    try {
      success = await downloadVerse(key);
    } catch (_) {
      // The item remains in the queue for a later retry.
    }
    if (success) {
      await database.delete(
        QuizSchema.audioDownloadQueue,
        where: 'id = ?',
        whereArgs: [id],
      );
      return;
    }
    final attempts = (row['attempts'] as int) + 1;
    final retryAt = _now().add(Duration(seconds: 30 * (1 << (attempts - 1))));
    await database.update(
      QuizSchema.audioDownloadQueue,
      {
        'state': attempts >= 3 ? 'failed' : 'waiting',
        'attempts': attempts,
        'next_attempt_at': attempts >= 3
            ? null
            : retryAt.millisecondsSinceEpoch,
        'updated_at': _now().millisecondsSinceEpoch,
      },
      // Not one asked for again since the queue was emptied.
      where: "id = ? AND state = 'running'",
      whereArgs: [id],
    );
  }

  Future<void> dispose() async {
    await _networkSubscription?.cancel();
    _networkSubscription = null;
    await _running;
    _retry?.cancel();
  }
}
