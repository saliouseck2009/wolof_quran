import 'dart:developer';
import 'dart:io';

import 'package:quran/quran.dart' as quran;
import 'package:rxdart/rxdart.dart';

import '../../../core/services/audio_download_queue_service.dart';
import '../../../domain/entities/audio_mode.dart';
import '../../../domain/entities/ayah_audio.dart';
import '../../../domain/entities/queued_audio_download_task.dart';
import '../../../domain/entities/quiz/surah_sound.dart';
import '../../../domain/repositories/quiz/surah_sound_repository.dart';
import '../../datasources/audio_data_source.dart';
import '../../datasources/wolof_only_audio_data_source.dart';

/// Reads the same files as the tafsir of the app, whatever the player chose
/// to hear there, and downloads them through the same queue.
class SurahSoundRepositoryImpl implements SurahSoundRepository {
  final AudioDataSource _files;
  final WolofOnlyAudioDataSource _wolof;
  final AudioDownloadQueueService _queue;

  /// The recordings of the imam this person has: with the Arabic, whose Wolof
  /// was found in every verse, or his Wolof alone.
  final Future<String> Function() _imamId;
  final int? Function(int surah)? _wolofBytes;

  /// Known once a surah is watched.
  String _reciterId = imamSarrId;

  SurahSoundRepositoryImpl(
    this._files,
    this._wolof,
    this._queue, {
    Future<String> Function()? imamId,
    int? Function(int surah)? wolofBytes,
  }) : _imamId = imamId ?? (() async => imamSarrId),
       _wolofBytes = wolofBytes;

  @override
  double megabytes(int surah) {
    final bytes = _reciterId == wolofArchiveId
        ? _wolofBytes?.call(surah)
        : null;
    return bytes == null ? _megabytes[surah - 1] : bytes / 1e6;
  }

  @override
  Stream<SurahSound> watch(int surah) =>
      Stream.fromFuture(_imamId()).switchMap((id) {
        _reciterId = id;
        return _watch(id, surah);
      });

  Stream<SurahSound> _watch(String reciterId, int surah) => _queue.tasks
      .map(
        (tasks) => tasks
            .where(
              (task) =>
                  task.reciterId == reciterId && task.surahNumber == surah,
            )
            .firstOrNull,
      )
      .distinct((a, b) => a?.status == b?.status && a?.progress == b?.progress)
      .switchMap((task) => Stream.fromFuture(_state(reciterId, surah, task)))
      .distinct();

  Future<SurahSound> _state(
    String reciterId,
    int surah,
    QueuedAudioDownloadTask? task,
  ) async {
    if (task != null) {
      if (task.isFailed) return const SurahSoundFailed();
      if (!task.isCompleted) return SurahSoundLoading(task.progress);
    }
    final whole = {
      for (final audio in await _files.getAyahAudios(reciterId, surah))
        if (audio.ayahNumber > 0) audio.ayahNumber: audio,
    };
    if (whole.length < quran.getVerseCount(surah)) {
      return SurahSoundMissing(outdated: whole.isNotEmpty);
    }
    if (reciterId == wolofArchiveId) {
      return SurahSoundReady({
        for (final MapEntry(:key, :value) in whole.entries)
          key: VerseSound(whole: null, wolof: value.localPath),
      });
    }
    final List<AyahAudio> wolof;
    try {
      wolof = await _wolof.wolofOnly([...whole.values]);
    } on FileSystemException catch (error) {
      log('Wolof of surah $surah not prepared: $error');
      return const SurahSoundUnprepared();
    }
    final verses = {
      for (final audio in wolof)
        audio.ayahNumber: VerseSound(
          whole: whole[audio.ayahNumber]!.localPath,
          wolof: audio.localPath,
        ),
    };
    // The same file twice: where its Wolof starts is not known, and a
    // question would give its answer in Arabic.
    return verses.values.any((sound) => sound.whole == sound.wolof)
        ? const SurahSoundMissing(outdated: true)
        : SurahSoundReady(verses);
  }

  @override
  Future<void> download(int surah) async {
    final reciterId = _reciterId = await _imamId();
    final result = await _queue.enqueue(reciterId, surah);
    if (result != EnqueueAudioDownloadResult.alreadyDownloaded) return;
    // The player has just read its size and asked for it.
    await _queue.enqueueUpdates(reciterId, [surah], mobileDataAllowed: true);
  }

  /// Of each surah, from the sizes in
  /// `docs/quiz/decoupe-wolof/debuts-wolof.json`.
  static const List<double> _megabytes = [
    1.1, 103.0, 105.3, 76.6, 54.5, 59.9, 63.7, 23.5, 53.6, 32.5, //
    36.0, 38.0, 16.8, 16.3, 12.8, 34.6, 31.8, 33.0, 19.5, 26.2, //
    23.4, 24.1, 20.1, 27.1, 18.2, 27.4, 24.6, 33.0, 16.8, 12.9, //
    8.4, 7.1, 26.7, 15.2, 14.0, 13.9, 17.3, 15.0, 21.6, 23.3, //
    16.7, 15.9, 15.4, 6.7, 8.7, 11.4, 10.1, 10.7, 6.6, 7.6, //
    7.3, 6.4, 7.3, 7.2, 8.7, 9.2, 11.6, 8.7, 8.9, 6.7, //
    3.8, 3.2, 3.4, 4.6, 5.3, 5.0, 6.4, 6.0, 5.9, 4.5, //
    4.0, 5.0, 3.6, 5.0, 3.3, 4.8, 3.6, 8.8, 11.2, 9.3, //
    2.8, 2.4, 7.6, 5.8, 6.0, 3.9, 3.7, 5.4, 8.4, 1.5, //
    1.8, 1.5, 0.8, 0.5, 0.8, 1.4, 0.5, 1.6, 0.8, 0.9, //
    0.8, 0.6, 0.3, 0.7, 0.5, 0.4, 0.6, 0.3, 0.5, 0.4, //
    0.5, 0.2, 0.4, 0.5, //
  ];
}
