import 'dart:io';

import 'package:path/path.dart' as p;

import '../../domain/entities/corrected_surah_audio.dart';

/// Recognises, without network, the files of an archive that was corrected
/// since. It looks for the known old files, never for "not the expected size":
/// an archive corrected after the release of the app, or surah 2, encoded
/// again with the same audio, must not look outdated.
///
/// The sizes come from every version of the archives put online, compared
/// verse by verse (docs/quiz/PROPOSITION-AUDIO-CORRIGE.md).
abstract final class CorrectedAudioDataSource {
  static const Map<String, List<CorrectedSurahAudio>> corrections = {
    'imamsarr': [
      CorrectedSurahAudio(
        surahNumber: 9,
        markerAyah: 119,
        oldSizes: {72370},
        megabytes: 52,
      ),
      CorrectedSurahAudio(
        surahNumber: 11,
        markerAyah: 1,
        oldSizes: {88663},
        megabytes: 35,
      ),
      CorrectedSurahAudio(
        surahNumber: 17,
        markerAyah: 52,
        oldSizes: {454180},
        megabytes: 31,
      ),
      CorrectedSurahAudio(
        surahNumber: 19,
        markerAyah: 87,
        oldSizes: {220063},
        megabytes: 19,
      ),
      CorrectedSurahAudio(
        surahNumber: 26,
        markerAyah: 106,
        oldSizes: {51291},
        megabytes: 27,
      ),
      CorrectedSurahAudio(
        surahNumber: 28,
        markerAyah: 27,
        oldSizes: {268396},
        megabytes: 31,
      ),
      CorrectedSurahAudio(
        surahNumber: 29,
        markerAyah: 39,
        oldSizes: {272286},
        megabytes: 17,
      ),
      CorrectedSurahAudio(
        surahNumber: 35,
        markerAyah: 18,
        oldSizes: {63291},
        megabytes: 14,
      ),
      CorrectedSurahAudio(
        surahNumber: 46,
        markerAyah: 11,
        oldSizes: {357427},
        megabytes: 11,
      ),
      CorrectedSurahAudio(
        surahNumber: 55,
        markerAyah: 42,
        oldSizes: {306758},
        megabytes: 9,
      ),
      CorrectedSurahAudio(
        surahNumber: 83,
        markerAyah: 27,
        oldSizes: {186875, 175456},
        megabytes: 8,
      ),
      CorrectedSurahAudio(
        surahNumber: 85,
        markerAyah: 20,
        oldSizes: {719004},
        megabytes: 6,
      ),
    ],
  };

  static CorrectedSurahAudio? correctionOf(String reciterId, int surahNumber) {
    for (final correction in corrections[reciterId] ?? const []) {
      if (correction.surahNumber == surahNumber) return correction;
    }
    return null;
  }

  /// Whether [surahDir] holds the old files of [correction]. A missing marker
  /// counts: the oldest archives named their files in ways the app cannot
  /// read (surah 83 until November 2026).
  static bool isOutdated(Directory surahDir, CorrectedSurahAudio correction) {
    final surah = '${correction.surahNumber}'.padLeft(3, '0');
    final ayah = '${correction.markerAyah}'.padLeft(3, '0');
    final marker = File(p.join(surahDir.path, '$surah-$ayah.mp3'));
    if (!marker.existsSync()) return true;
    return correction.oldSizes.contains(marker.lengthSync());
  }
}
