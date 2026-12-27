import 'dart:developer';

import '../../domain/entities/surah_audio_status.dart';
import '../../domain/entities/ayah_audio.dart';
import '../../domain/repositories/audio_repository.dart';
import '../datasources/audio_data_source.dart';
import '../datasources/reciter_data_source.dart';
import '../datasources/wolof_only_audio_data_source.dart';

/// Implementation of AudioRepository
class AudioRepositoryImpl implements AudioRepository {
  final AudioDataSource localDataSource;

  /// The choice of the user, and the files it needs. Without them, the audio
  /// is always heard as it is.
  final ReciterDataSource? reciters;
  final WolofOnlyAudioDataSource? wolofOnlyDataSource;

  AudioRepositoryImpl(
    this.localDataSource, {
    this.reciters,
    this.wolofOnlyDataSource,
  });

  @override
  Future<void> downloadSurahAudio(
    String reciterId,
    int surahNumber, {
    Function(double progress)? onProgress,
  }) async {
    await localDataSource.downloadSurahAudio(
      reciterId,
      surahNumber,
      onProgress: onProgress,
    );
  }

  @override
  Future<bool> isSurahAudioDownloaded(String reciterId, int surahNumber) async {
    return await localDataSource.isSurahAudioDownloaded(reciterId, surahNumber);
  }

  @override
  Future<SurahAudioStatus> getSurahAudioStatus(
    String reciterId,
    int surahNumber,
  ) async {
    return await localDataSource.getSurahAudioStatus(reciterId, surahNumber);
  }

  @override
  Future<List<int>> getDownloadedSurahs(String reciterId) async {
    return await localDataSource.getDownloadedSurahs(reciterId);
  }

  @override
  Future<List<AyahAudio>> getAyahAudios(
    String reciterId,
    int surahNumber,
  ) async {
    final whole = await localDataSource.getAyahAudios(reciterId, surahNumber);
    final wolof = wolofOnlyDataSource;
    if (whole.isEmpty || wolof == null) return whole;
    if (!(await reciters?.isWolofOnly(reciterId) ?? false)) return whole;
    try {
      return await wolof.wolofOnly(whole);
    } catch (e) {
      // No room left on the phone, most likely: better the whole verses than
      // no sound.
      log('Wolof only not ready for surah $surahNumber: $e');
      return whole;
    }
  }

  @override
  Future<void> warmUpAyahDurations(String reciterId, int surahNumber) async {
    await localDataSource.warmUpAyahDurations(reciterId, surahNumber);
  }

  @override
  Future<void> deleteSurahAudio(String reciterId, int surahNumber) async {
    await localDataSource.deleteSurahAudio(reciterId, surahNumber);
    try {
      await wolofOnlyDataSource?.delete(reciterId, surahNumber);
    } catch (e) {
      log('Wolof only files of surah $surahNumber not deleted: $e');
    }
  }

  @override
  Future<String> getSurahAudioPath(String reciterId, int surahNumber) async {
    return await localDataSource.getSurahAudioPath(reciterId, surahNumber);
  }
}
