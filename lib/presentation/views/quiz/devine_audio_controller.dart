import 'dart:async';

import '../../../data/datasources/quiz/quiz_audio_cache.dart';
import '../../../data/datasources/quiz/quiz_audio_download_queue.dart';
import '../../../data/datasources/quiz/quiz_audio_verse_source.dart';
import '../../../domain/entities/quiz/devine_catalog.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../service_locator.dart';

class DevineAudioProgress {
  const DevineAudioProgress({
    required this.downloadedBytes,
    required this.totalBytes,
    required this.ready,
  });

  final int downloadedBytes;
  final int totalBytes;
  final bool ready;
}

/// Queues a frozen series, then observes verified cache files. The queue
/// continues its work if the screen is closed.
class DevineAudioController {
  DevineAudioController({
    required this.cache,
    required this.source,
    required this.queue,
  });

  final QuizAudioCache cache;
  final QuizAudioVerseSource source;
  final QuizAudioDownloadQueue queue;

  QuizAudioKey _key(int surah, int ayah) => QuizAudioKey(
    reciterId: source.reciterId,
    bitrateKbps: source.bitrateKbps,
    surah: surah,
    ayah: ayah,
  );

  static Future<DevineAudioController> registered() async {
    await initializeQuizAudioDownloads();
    return DevineAudioController(
      cache: locator<QuizAudioCache>(),
      source: locator<QuizAudioVerseSource>(),
      queue: locator<QuizAudioDownloadQueue>(),
    );
  }

  List<QuizAudioKey> _keys(Iterable<QuizItem> items) {
    final keys = <String, QuizAudioKey>{};
    for (final item in items) {
      for (var ayah = item.link.ayah; ayah <= item.link.ayahEnd; ayah++) {
        final key = _key(item.link.surah, ayah);
        keys[key.value] = key;
      }
    }
    return keys.values.toList();
  }

  Future<void> queueSeries(QuizSession session) async {
    for (final key in _keys(session.items)) {
      await queue.enqueue(
        key: key,
        groupId: session.id,
        purpose: 'series',
        priority: 100,
        wifiOnly: false,
      );
    }
    unawaited(queue.runReady());
  }

  /// Queues the rest of [level] in the background, on Wi-Fi only when
  /// [wifiOnly] (« Seulement en Wi-Fi »).
  Future<void> queueRemainingLevel(
    DevineCatalog catalog,
    String level, {
    required bool wifiOnly,
  }) async {
    for (final excerpt in catalog.excerpts.where((e) => e.level == level)) {
      for (var ayah = excerpt.startAyah; ayah <= excerpt.endAyah; ayah++) {
        final key = _key(excerpt.surah, ayah);
        await queue.enqueue(
          key: key,
          groupId: level,
          purpose: 'level',
          priority: 10,
          wifiOnly: wifiOnly,
        );
      }
    }
    unawaited(queue.runReady());
  }

  Stream<DevineAudioProgress> preparation(QuizSession session) async* {
    final keys = _keys(session.items);
    final total = keys.fold<int>(
      0,
      (sum, key) =>
          sum + (source.expectedBytes['${key.surah}:${key.ayah}'] ?? 0),
    );
    while (true) {
      var downloaded = 0;
      var cached = 0;
      for (final key in keys) {
        final expected = source.expectedBytes['${key.surah}:${key.ayah}'];
        final file = await cache.find(key, expectedBytes: expected);
        if (file == null) continue;
        cached++;
        downloaded += expected ?? await file.length();
      }
      final ready = cached == keys.length;
      yield DevineAudioProgress(
        downloadedBytes: downloaded,
        totalBytes: total,
        ready: ready,
      );
      if (ready) return;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  }

  Future<List<String>?> paths(QuizItem item) async {
    final result = <String>[];
    for (var ayah = item.link.ayah; ayah <= item.link.ayahEnd; ayah++) {
      final key = _key(item.link.surah, ayah);
      final file = await cache.find(
        key,
        expectedBytes: source.expectedBytes['${key.surah}:$ayah'],
      );
      if (file == null) return null;
      result.add(file.path);
    }
    return result;
  }

  Future<List<String>?> retry(QuizItem item) async {
    final files = await source.excerpt(
      item.link.surah,
      item.link.ayah,
      item.link.ayahEnd,
    );
    return files?.map((file) => file.path).toList();
  }
}
