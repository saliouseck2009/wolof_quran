import 'dart:io';

import 'quiz_audio_cache.dart';
import 'quiz_audio_download_client.dart';

/// The recitation of the quiz, verse by verse: from the phone, or from the
/// address Quran Foundation gives. No other site is tried.
class QuizAudioVerseSource {
  QuizAudioVerseSource({
    required this.client,
    required this.cache,
    required this.reciterId,
    required this.bitrateKbps,
    required this.addressOf,
    required this.expectedBytes,
  });

  final QuizAudioDownloadClient client;
  final QuizAudioCache cache;
  final String reciterId;
  final int bitrateKbps;

  /// Null for a verse that was taken away.
  final Future<String?> Function(int surah, int ayah) addressOf;

  /// Only to announce a size before anything comes.
  final Map<String, int> expectedBytes;

  Future<File?> verse(int surah, int ayah) async {
    final key = QuizAudioKey(
      reciterId: reciterId,
      bitrateKbps: bitrateKbps,
      surah: surah,
      ayah: ayah,
    );
    final clearCount = cache.clearCount;
    final cached = await cache.find(key);
    if (cached != null) return cached;
    try {
      final url = await addressOf(surah, ayah);
      if (url == null) return null;
      final download = await client.download(Uri.parse(url));
      await cache.store(key, download, source: url, clearCount: clearCount);
      // Its voice may have been taken away while it was on its way.
      return await cache.find(key);
    } catch (_) {
      return null;
    }
  }

  /// Returns local files in verse order. No basmala is inserted.
  Future<List<File>?> excerpt(int surah, int startAyah, int endAyah) async {
    if (endAyah < startAyah) throw RangeError('Invalid excerpt');
    final files = <File>[];
    for (var ayah = startAyah; ayah <= endAyah; ayah++) {
      final file = await verse(surah, ayah);
      if (file == null) return null;
      files.add(file);
    }
    return files;
  }
}
