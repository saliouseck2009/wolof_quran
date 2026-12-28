import 'dart:developer';

import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/surah_audio_status.dart';
import '../../domain/entities/ayah_audio.dart';
import '../../domain/repositories/audio_repository.dart';
import '../datasources/audio_data_source.dart';
import '../datasources/joined_audio_data_source.dart';
import '../datasources/reciter_data_source.dart';
import '../datasources/wolof_only_audio_data_source.dart';

/// Implementation of AudioRepository
class AudioRepositoryImpl implements AudioRepository {
  final AudioDataSource localDataSource;

  /// The choice of the user, and the files it needs. Without them, the audio
  /// is always heard as it is.
  final ReciterDataSource? reciters;
  final WolofOnlyAudioDataSource? wolofOnlyDataSource;
  final JoinedAudioDataSource? joinedDataSource;

  /// The version of the files of an archive, see
  /// `AudioLocalDataSource.receivedVersion`.
  final Future<int?> Function(String archiveId, int surahNumber)?
  receivedVersion;

  /// See `AudioArchive.wolofGains`.
  final Future<int> Function(String reciterId, int surahNumber)? wolofGain;

  /// See `AudioLocalDataSource.releaseWolof`.
  final Future<bool> Function(String reciterId, int surahNumber)? wolofReleaser;

  AudioRepositoryImpl(
    this.localDataSource, {
    this.reciters,
    this.wolofOnlyDataSource,
    this.joinedDataSource,
    this.receivedVersion,
    this.wolofGain,
    this.wolofReleaser,
    this.beforePlaying,
  });

  /// See `RecitationKeeper.beforePlaying`.
  final Future<void> Function(String reciterId, int surahNumber)? beforePlaying;

  Future<AudioMode> modeOf(String reciterId) async =>
      await reciters?.modeOf(reciterId) ?? AudioMode.arabicAndWolof;

  Future<void> keepSelection() async => await reciters?.keepSelection();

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
    // Someone who downloads for a reciter keeps him, even if the reciter
    // offered at first changes later.
    await keepSelection();
  }

  @override
  Future<bool> isSurahAudioDownloaded(String reciterId, int surahNumber) async {
    for (final id in archivesFor(reciterId, await modeOf(reciterId))) {
      if (!await localDataSource.isSurahAudioDownloaded(id, surahNumber)) {
        return false;
      }
    }
    return true;
  }

  @override
  Future<SurahAudioStatus> getSurahAudioStatus(
    String reciterId,
    int surahNumber,
  ) async {
    final status = await localDataSource.getSurahAudioStatus(
      reciterId,
      surahNumber,
    );
    if (!status.isDownloaded ||
        await isSurahAudioDownloaded(reciterId, surahNumber)) {
      return status;
    }
    return SurahAudioStatus(
      surahNumber: surahNumber,
      reciterId: reciterId,
      localPath: status.localPath,
    );
  }

  @override
  Future<List<int>> getDownloadedSurahs(String reciterId) async {
    return await localDataSource.getDownloadedSurahs(reciterId);
  }

  @override
  Future<List<AyahAudio>> getAyahAudios(
    String reciterId,
    int surahNumber, {
    AudioMode? mode,
  }) async {
    await beforePlaying?.call(reciterId, surahNumber);
    final own = await localDataSource.getAyahAudios(reciterId, surahNumber);
    if (own.isEmpty) return own;
    final heard = mode ?? await modeOf(reciterId);
    if (joinedDataSource == null || !needsWolofArchive(reciterId, heard)) {
      return asHeard(own, const [], surahNumber, heard);
    }

    // Nothing, rather than the recitation alone: the person is asked first.
    final wolof = await localDataSource.getAyahAudios(
      wolofArchiveFor(reciterId),
      surahNumber,
    );
    if (wolof.isEmpty) return const [];
    return asHeard(own, wolof, surahNumber, heard);
  }

  /// The files to play for these verses of a reciter: his own, or prepared
  /// from them, and from the same verses of [wolof].
  Future<List<AyahAudio>> asHeard(
    List<AyahAudio> own,
    List<AyahAudio> wolof,
    int surahNumber,
    AudioMode heard,
  ) async {
    final AyahAudio(:reciterId) = own.first;
    if (heard == AudioMode.wolofOnly) return _wolofOnly(own, surahNumber);
    final joined = joinedDataSource;
    if (joined == null || !needsWolofArchive(reciterId, heard)) return own;
    return joined.joined(
      own,
      wolof,
      wolofGain: await wolofGain?.call(reciterId, surahNumber) ?? 0,
      version: [
        for (final id in [reciterId, wolofArchiveFor(reciterId)])
          await receivedVersion?.call(id, surahNumber) ?? 0,
      ].join('+'),
    );
  }

  Future<List<AyahAudio>> _wolofOnly(
    List<AyahAudio> whole,
    int surahNumber,
  ) async {
    try {
      return await wolofOnlyDataSource?.wolofOnly(whole) ?? whole;
    } catch (e) {
      // No room left on the phone, most likely: better the whole verses than
      // no sound.
      log('Wolof only not ready for surah $surahNumber: $e');
      return whole;
    }
  }

  @override
  Future<void> warmUpAyahDurations(String reciterId, int surahNumber) async {
    for (final id in archivesFor(reciterId, await modeOf(reciterId))) {
      await localDataSource.warmUpAyahDurations(id, surahNumber);
    }
  }

  @override
  Future<void> deleteSurahAudio(String reciterId, int surahNumber) async {
    await localDataSource.deleteSurahAudio(reciterId, surahNumber);
    try {
      await wolofOnlyDataSource?.delete(reciterId, surahNumber);
      await joinedDataSource?.delete(reciterId, surahNumber);
    } catch (e) {
      log('Prepared files of surah $surahNumber not deleted: $e');
    }
  }

  @override
  Future<String> getSurahAudioPath(String reciterId, int surahNumber) async {
    return await localDataSource.getSurahAudioPath(reciterId, surahNumber);
  }

  @override
  Future<bool> releaseWolof(String reciterId, int surahNumber) async =>
      await wolofReleaser?.call(reciterId, surahNumber) ?? false;
}
