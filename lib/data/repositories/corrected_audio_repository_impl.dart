import 'dart:developer';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/corrected_surah_audio.dart';
import '../../domain/repositories/corrected_audio_repository.dart';
import '../../domain/repositories/download_repository.dart';
import '../datasources/audio_local_data_source.dart';
import '../datasources/corrected_audio_data_source.dart';

class CorrectedAudioRepositoryImpl implements CorrectedAudioRepository {
  final DownloadRepository _downloads;
  final AudioLocalDataSource _audio;

  CorrectedAudioRepositoryImpl(this._downloads, this._audio);

  static String _dismissedKey(String reciterId) =>
      'corrected_audio_dismissed_$reciterId';

  @override
  Future<List<CorrectedSurahAudio>> outdatedSurahs(String reciterId) async {
    final corrections = CorrectedAudioDataSource.corrections[reciterId];
    if (corrections == null) return const [];

    final downloaded = {
      for (final surah in await _downloads.getDownloadedSurahs(reciterId))
        if (surah.isComplete) surah.surahNumber,
    };
    final outdated = <CorrectedSurahAudio>[];
    for (final correction in corrections) {
      final surah = correction.surahNumber;
      if (!downloaded.contains(surah)) continue;
      // The corrected files are there, and wait for the player.
      if (_audio.isReplacementReady(reciterId, surah)) continue;
      try {
        final directory = Directory(
          await _audio.getSurahAudioPath(reciterId, surah),
        );
        if (CorrectedAudioDataSource.isOutdated(directory, correction)) {
          outdated.add(correction);
        }
      } on FileSystemException catch (e) {
        log('Corrected audio: surah $surah not checked: $e');
      }
    }
    return outdated;
  }

  @override
  Future<Set<int>> dismissedSurahs(String reciterId) async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final surah
          in prefs.getStringList(_dismissedKey(reciterId)) ?? const <String>[])
        ?int.tryParse(surah),
    };
  }

  @override
  Future<void> dismiss(String reciterId, Iterable<int> surahNumbers) async {
    final all = {...await dismissedSurahs(reciterId), ...surahNumbers};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_dismissedKey(reciterId), [
      for (final surah in all) '$surah',
    ]);
  }
}
