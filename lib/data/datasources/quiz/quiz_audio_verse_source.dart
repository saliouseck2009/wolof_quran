import 'dart:io';

import 'package:quran/quran.dart' as quran;

import 'quiz_audio_cache.dart';
import 'quiz_audio_download_client.dart';

/// Quran-wide one-based verse number used by Islamic Network.
int globalVerseNumber(int surah, int ayah) {
  if (surah < 1 ||
      surah > 114 ||
      ayah < 1 ||
      ayah > quran.getVerseCount(surah)) {
    throw RangeError('Invalid verse $surah:$ayah');
  }
  var result = ayah;
  for (var previous = 1; previous < surah; previous++) {
    result += quran.getVerseCount(previous);
  }
  return result;
}

class QuizAudioVerseSource {
  QuizAudioVerseSource({
    required this.client,
    required this.cache,
    required this.reciterId,
    required this.bitrateKbps,
    required this.primaryUrl,
    required this.fallbackUrl,
    required this.expectedBytes,
  });

  final QuizAudioDownloadClient client;
  final QuizAudioCache cache;
  final String reciterId;
  final int bitrateKbps;
  final String primaryUrl;
  final String fallbackUrl;
  final Map<String, int> expectedBytes;

  Future<File?> verse(int surah, int ayah) async {
    final number = globalVerseNumber(surah, ayah);
    final key = QuizAudioKey(
      reciterId: reciterId,
      bitrateKbps: bitrateKbps,
      surah: surah,
      ayah: ayah,
    );
    final expected = expectedBytes['$surah:$ayah'];
    final cached = await cache.find(key, expectedBytes: expected);
    if (cached != null) return cached;

    if (expected != null) {
      try {
        final url = primaryUrl.replaceAll(
          '{SSSAAA}',
          '${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}',
        );
        final download = await client.download(Uri.parse(url));
        return await cache.store(
          key,
          download,
          source: 'everyayah',
          expectedBytes: expected,
        );
      } catch (_) {
        // The alternate CDN uses its own declared file size.
      }
    }
    try {
      final url = fallbackUrl.replaceAll('{N}', '$number');
      final download = await client.download(Uri.parse(url));
      return await cache.store(key, download, source: 'islamic_network');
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
