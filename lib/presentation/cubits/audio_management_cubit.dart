import 'dart:async';
import 'dart:developer';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/queued_audio_download_task.dart';
import '../../domain/entities/surah_audio_status.dart';
import '../../domain/entities/ayah_audio.dart';
import '../../domain/usecases/download_surah_audio_usecase.dart';
import '../../domain/usecases/get_surah_audio_status_usecase.dart';
import '../../domain/usecases/get_ayah_audios_usecase.dart';
import '../../domain/repositories/download_repository.dart';
import '../../core/services/audio_download_queue_service.dart';
import '../../core/services/audio_player_service.dart';
import '../../domain/repositories/audio_repository.dart';
import '../../service_locator.dart';

// States
abstract class AudioManagementState extends Equatable {
  const AudioManagementState();

  @override
  List<Object?> get props => [];
}

class AudioManagementInitial extends AudioManagementState {}

class AudioManagementLoading extends AudioManagementState {}

class AudioManagementLoaded extends AudioManagementState {
  final Map<String, SurahAudioStatus>
  surahStatusMap; // Key: "reciterId_surahNumber"
  final Map<String, List<AyahAudio>>
  ayahAudiosMap; // Key: "reciterId_surahNumber"

  const AudioManagementLoaded({
    required this.surahStatusMap,
    required this.ayahAudiosMap,
  });

  AudioManagementLoaded copyWith({
    Map<String, SurahAudioStatus>? surahStatusMap,
    Map<String, List<AyahAudio>>? ayahAudiosMap,
  }) {
    return AudioManagementLoaded(
      surahStatusMap: surahStatusMap ?? this.surahStatusMap,
      ayahAudiosMap: ayahAudiosMap ?? this.ayahAudiosMap,
    );
  }

  String _getKey(String reciterId, int surahNumber) =>
      '${reciterId}_$surahNumber';

  SurahAudioStatus? getSurahStatus(String reciterId, int surahNumber) {
    return surahStatusMap[_getKey(reciterId, surahNumber)];
  }

  List<AyahAudio> getAyahAudios(String reciterId, int surahNumber) {
    return ayahAudiosMap[_getKey(reciterId, surahNumber)] ?? [];
  }

  @override
  List<Object?> get props => [surahStatusMap, ayahAudiosMap];
}

class AudioManagementError extends AudioManagementState {
  final String message;

  const AudioManagementError(this.message);

  @override
  List<Object> get props => [message];
}

class AudioDownloading extends AudioManagementState {
  final String reciterId;
  final int surahNumber;
  final double progress;
  final Map<String, SurahAudioStatus> previousSurahStatusMap;
  final Map<String, List<AyahAudio>> previousAyahAudiosMap;

  const AudioDownloading({
    required this.reciterId,
    required this.surahNumber,
    required this.progress,
    required this.previousSurahStatusMap,
    required this.previousAyahAudiosMap,
  });

  @override
  List<Object> get props => [
    reciterId,
    surahNumber,
    progress,
    previousSurahStatusMap,
    previousAyahAudiosMap,
  ];
}

class AudioDownloadAlreadyInProgress extends AudioManagementState {
  final String reciterId;
  final int surahNumber;
  final Map<String, SurahAudioStatus> surahStatusMap;
  final Map<String, List<AyahAudio>> ayahAudiosMap;

  const AudioDownloadAlreadyInProgress({
    required this.reciterId,
    required this.surahNumber,
    required this.surahStatusMap,
    required this.ayahAudiosMap,
  });

  String _getKey(String reciterId, int surahNumber) =>
      '${reciterId}_$surahNumber';

  SurahAudioStatus? getSurahStatus(String reciterId, int surahNumber) =>
      surahStatusMap[_getKey(reciterId, surahNumber)];

  List<AyahAudio> getAyahAudios(String reciterId, int surahNumber) =>
      ayahAudiosMap[_getKey(reciterId, surahNumber)] ?? [];

  @override
  List<Object> get props => [
    reciterId,
    surahNumber,
    surahStatusMap,
    ayahAudiosMap,
  ];
}

// Events
abstract class AudioManagementEvent extends Equatable {
  const AudioManagementEvent();

  @override
  List<Object> get props => [];
}

class LoadAudioData extends AudioManagementEvent {}

class DownloadSurahAudio extends AudioManagementEvent {
  final String reciterId;
  final int surahNumber;

  const DownloadSurahAudio({
    required this.reciterId,
    required this.surahNumber,
  });

  @override
  List<Object> get props => [reciterId, surahNumber];
}

class RefreshSurahStatus extends AudioManagementEvent {
  final String reciterId;
  final int surahNumber;

  const RefreshSurahStatus({
    required this.reciterId,
    required this.surahNumber,
  });

  @override
  List<Object> get props => [reciterId, surahNumber];
}

class LoadAyahAudios extends AudioManagementEvent {
  final String reciterId;
  final int surahNumber;

  const LoadAyahAudios({required this.reciterId, required this.surahNumber});

  @override
  List<Object> get props => [reciterId, surahNumber];
}

class PlayAyahAudio extends AudioManagementEvent {
  final AyahAudio ayahAudio;
  final String? surahName;

  const PlayAyahAudio({required this.ayahAudio, this.surahName});

  @override
  List<Object> get props => [ayahAudio, if (surahName != null) surahName!];
}

class PlaySurahPlaylist extends AudioManagementEvent {
  final String reciterId;
  final int surahNumber;
  final String? surahName;
  final int startAyahIndex;

  const PlaySurahPlaylist({
    required this.reciterId,
    required this.surahNumber,
    this.surahName,
    this.startAyahIndex = 0,
  });

  @override
  List<Object> get props => [
    reciterId,
    surahNumber,
    startAyahIndex,
    if (surahName != null) surahName!,
  ];
}

// Cubit
class AudioManagementCubit extends Cubit<AudioManagementState> {
  final DownloadSurahAudioUseCase downloadSurahAudioUseCase;
  final GetSurahAudioStatusUseCase getSurahAudioStatusUseCase;
  final GetAyahAudiosUseCase getAyahAudiosUseCase;
  final AudioPlayerService audioPlayerService;
  final DownloadRepository downloadRepository;
  final AudioRepository _audioRepository = locator<AudioRepository>();

  /// Downloads the voices that may need two archives. Imam Sarr keeps the
  /// direct way.
  final AudioDownloadQueueService? downloadQueue;

  /// Size of the Wolof of a surah, when the catalogue tells it.
  final Future<int?> Function(String reciterId, int surahNumber)? wolofBytes;

  StreamSubscription<double>? _downloadStreamSubscription;

  AudioManagementCubit({
    required this.downloadSurahAudioUseCase,
    required this.getSurahAudioStatusUseCase,
    required this.getAyahAudiosUseCase,
    required this.audioPlayerService,
    required this.downloadRepository,
    this.downloadQueue,
    this.wolofBytes,
  }) : super(AudioManagementInitial());

  /// Whether only the Wolof of this surah is missing, so that it can be heard
  /// in Arabic meanwhile, and how much there is to download. [mode] is a way
  /// to hear the reciter that is not his setting yet.
  Future<({bool isMissing, int? bytes})> missingWolof(
    String reciterId,
    int surahNumber, {
    AudioMode? mode,
  }) async {
    if (reciterId == imamSarrId) return (isMissing: false, bytes: null);
    try {
      final surah = await downloadRepository.getDownloadedSurah(
        reciterId,
        surahNumber,
      );
      final isMissing =
          surah != null &&
          (surah.isWolofMissing ||
              surah.isComplete &&
                  mode != null &&
                  needsWolofArchive(reciterId, mode) &&
                  !(await _audioRepository.getSurahAudioStatus(
                    wolofArchiveFor(reciterId),
                    surahNumber,
                  )).isDownloaded);
      if (isMissing) {
        return (
          isMissing: true,
          bytes: await wolofBytes?.call(reciterId, surahNumber),
        );
      }
    } catch (e) {
      log('Missing Wolof not checked: $e');
    }
    return (isMissing: false, bytes: null);
  }

  @override
  Future<void> close() {
    _downloadStreamSubscription?.cancel();
    return super.close();
  }

  /// Delete a downloaded surah (files + database) and refresh status.
  Future<void> deleteSurahAudio(String reciterId, int surahNumber) async {
    if (reciterId == wolofArchiveId) {
      // Another reciter may still need it.
      await _releaseWolof(reciterId, surahNumber);
      return refreshSurahStatus(reciterId, surahNumber);
    }
    try {
      await _audioRepository.deleteSurahAudio(reciterId, surahNumber);
    } catch (e) {
      log('Failed to delete local surah audio: $e');
    }
    try {
      await downloadRepository.removeSurahDownload(reciterId, surahNumber);
    } catch (e) {
      log('Failed to remove download record: $e');
    }
    if (reciterId != imamSarrId) await _releaseWolof(reciterId, surahNumber);
    await refreshSurahStatus(reciterId, surahNumber);
  }

  /// The Wolof is shared: it goes with the last reciter who keeps it.
  Future<void> _releaseWolof(String reciterId, int surahNumber) async {
    try {
      if (!await _audioRepository.releaseWolof(reciterId, surahNumber)) return;
      await downloadRepository.removeSurahDownload(
        wolofArchiveFor(reciterId),
        surahNumber,
      );
    } catch (e) {
      log('Failed to delete the Wolof of surah $surahNumber: $e');
    }
  }

  /// Follows in this cubit a surah downloaded by the queue: it goes on there
  /// if the app is closed.
  Future<void> _downloadThroughQueue(
    AudioDownloadQueueService queue,
    String reciterId,
    int surahNumber,
    AudioMode? mode,
  ) async {
    final (statuses, audios) = switch (state) {
      AudioManagementLoaded(:final surahStatusMap, :final ayahAudiosMap) => (
        surahStatusMap,
        ayahAudiosMap,
      ),
      _ => (
        const <String, SurahAudioStatus>{},
        const <String, List<AyahAudio>>{},
      ),
    };
    void show(double progress) => emit(
      AudioDownloading(
        reciterId: reciterId,
        surahNumber: surahNumber,
        progress: progress,
        previousSurahStatusMap: statuses,
        previousAyahAudiosMap: audios,
      ),
    );

    show(0);
    try {
      final archives = {
        if (mode != null) ...archivesFor(reciterId, mode),
        ...await queue.archivesOf(reciterId),
      }.toList();
      final withWolof = archives.length > 1;
      await queue.enqueue(reciterId, surahNumber, archives: archives);
      await for (final tasks in queue.tasks) {
        if (isClosed) return;
        final task = surahDownload(
          tasks,
          reciterId,
          surahNumber,
          withWolof: withWolof,
        );
        if (task == null) break;
        if (task.isFailed) {
          // Heard in Arabic only, the recitation is enough: its Wolof will come
          // when it is asked for.
          if (mode != AudioMode.arabicAndWolof &&
              await downloadRepository.isSurahDownloaded(
                reciterId,
                surahNumber,
              )) {
            break;
          }
          emit(AudioManagementError(task.error ?? ''));
          return;
        }
        show(task.progress);
      }
      await refreshSurahStatus(reciterId, surahNumber);
    } catch (e) {
      if (!isClosed) emit(AudioManagementError(e.toString()));
    }
  }

  /// Initialize with empty data
  void initialize() {
    emit(const AudioManagementLoaded(surahStatusMap: {}, ayahAudiosMap: {}));
  }

  /// Download surah audio, with what [mode] needs, or the setting without it
  Future<void> downloadSurahAudio(
    String reciterId,
    int surahNumber, {
    AudioMode? mode,
  }) async {
    final currentState = state;
    if (currentState is AudioDownloading) {
      final isSameSurah =
          currentState.reciterId == reciterId &&
          currentState.surahNumber == surahNumber;
      log(
        isSameSurah
            ? 'Ignoring duplicate download start for $reciterId/$surahNumber'
            : 'Ignoring concurrent download start for $reciterId/$surahNumber while '
                  '${currentState.reciterId}/${currentState.surahNumber} is already downloading',
      );
      return;
    }

    final queue = downloadQueue;
    if (queue != null && reciterId != imamSarrId) {
      return _downloadThroughQueue(queue, reciterId, surahNumber, mode);
    }

    final hasDownloadLock = downloadRepository.tryStartSurahDownload(
      reciterId,
      surahNumber,
    );
    if (!hasDownloadLock) {
      log(
        'Ignoring duplicate download start for $reciterId/$surahNumber because a lock is already held',
      );
      // If already in this state (e.g. rapid duplicate taps), do not re-emit.
      if (state is AudioDownloadAlreadyInProgress) {
        return;
      }
      Map<String, SurahAudioStatus> currentSurahStatusMap = {};
      Map<String, List<AyahAudio>> currentAyahAudiosMap = {};
      final stateSnapshot = state;
      if (stateSnapshot is AudioManagementLoaded) {
        currentSurahStatusMap = Map.from(stateSnapshot.surahStatusMap);
        currentAyahAudiosMap = Map.from(stateSnapshot.ayahAudiosMap);
      }
      emit(
        AudioDownloadAlreadyInProgress(
          reciterId: reciterId,
          surahNumber: surahNumber,
          surahStatusMap: currentSurahStatusMap,
          ayahAudiosMap: currentAyahAudiosMap,
        ),
      );
      return;
    }

    try {
      try {
        _downloadStreamSubscription?.cancel();

        // Get current state data
        Map<String, SurahAudioStatus> currentSurahStatusMap = {};
        Map<String, List<AyahAudio>> currentAyahAudiosMap = {};

        if (state is AudioManagementLoaded) {
          final loadedState = state as AudioManagementLoaded;
          currentSurahStatusMap = Map.from(loadedState.surahStatusMap);
          currentAyahAudiosMap = Map.from(loadedState.ayahAudiosMap);
        }

        // Emit initial downloading state so listeners can react even if the
        // download fails before progress callbacks fire.
        emit(
          AudioDownloading(
            reciterId: reciterId,
            surahNumber: surahNumber,
            progress: 0.0,
            previousSurahStatusMap: currentSurahStatusMap,
            previousAyahAudiosMap: currentAyahAudiosMap,
          ),
        );

        // Mark download as in progress in database
        try {
          await downloadRepository.markSurahAsInProgress(
            reciterId,
            surahNumber,
            '',
          );
        } catch (e) {
          log('Could not mark download in database: $e');
          // Continue with download even if database marking fails
        }

        await downloadSurahAudioUseCase.call(
          params: DownloadSurahAudioParams(
            reciterId: reciterId,
            surahNumber: surahNumber,
            onProgress: (progress) {
              emit(
                AudioDownloading(
                  reciterId: reciterId,
                  surahNumber: surahNumber,
                  progress: progress,
                  previousSurahStatusMap: currentSurahStatusMap,
                  previousAyahAudiosMap: currentAyahAudiosMap,
                ),
              );
            },
          ),
        );

        // Download completed, get the file path and mark as downloaded in database
        try {
          final downloadedSurah = await downloadRepository.getDownloadedSurah(
            reciterId,
            surahNumber,
          );
          if (downloadedSurah != null) {
            // Update the file path if needed and mark as complete
            final status = await getSurahAudioStatusUseCase(
              params: GetSurahAudioStatusParams(
                reciterId: reciterId,
                surahNumber: surahNumber,
              ),
            );

            if (status.isDownloaded && status.localPath != null) {
              await downloadRepository.markSurahAsDownloaded(
                reciterId,
                surahNumber,
                status.localPath!,
              );
            }
          }
        } catch (e) {
          log('Could not update download status in database: $e');
          // Continue even if database update fails
        }

        // Download completed, refresh status
        refreshSurahStatus(reciterId, surahNumber);
      } catch (e) {
        // Remove download record if it failed
        try {
          await downloadRepository.removeSurahDownload(reciterId, surahNumber);
        } catch (dbError) {
          log('Could not remove failed download from database: $dbError');
        }
        emit(AudioManagementError(e.toString()));
      }
    } finally {
      downloadRepository.finishSurahDownload(reciterId, surahNumber);
    }
  }

  /// Refresh surah audio status
  Future<void> refreshSurahStatus(String reciterId, int surahNumber) async {
    try {
      final currentState = state;

      // Get existing data from current state
      Map<String, SurahAudioStatus> currentSurahStatusMap = {};
      Map<String, List<AyahAudio>> currentAyahAudiosMap = {};

      if (currentState is AudioManagementLoaded) {
        currentSurahStatusMap = Map.from(currentState.surahStatusMap);
        currentAyahAudiosMap = Map.from(currentState.ayahAudiosMap);
      } else if (currentState is AudioDownloading) {
        currentSurahStatusMap = Map.from(currentState.previousSurahStatusMap);
        currentAyahAudiosMap = Map.from(currentState.previousAyahAudiosMap);
      } else if (currentState is AudioDownloadAlreadyInProgress) {
        currentSurahStatusMap = Map.from(currentState.surahStatusMap);
        currentAyahAudiosMap = Map.from(currentState.ayahAudiosMap);
      }

      // Check database for download status
      bool isDownloaded = false;
      try {
        isDownloaded = await downloadRepository.isSurahDownloaded(
          reciterId,
          surahNumber,
        );
      } catch (e) {
        // If database is not available, fallback to original method
        log(
          'Database not available, falling back to original status check: $e',
        );
        isDownloaded = false;
      }

      SurahAudioStatus status;
      if (isDownloaded) {
        // Get the downloaded surah info from database
        try {
          final downloadedSurah = await downloadRepository.getDownloadedSurah(
            reciterId,
            surahNumber,
          );
          status = SurahAudioStatus(
            reciterId: reciterId,
            surahNumber: surahNumber,
            isDownloaded: true,
            localPath: downloadedSurah?.filePath ?? '',
            downloadProgress: 1.0,
          );
        } catch (e) {
          // Fallback to original method if database fails
          status = await getSurahAudioStatusUseCase(
            params: GetSurahAudioStatusParams(
              reciterId: reciterId,
              surahNumber: surahNumber,
            ),
          );
        }
      } else {
        // Get status from original source
        status = await getSurahAudioStatusUseCase(
          params: GetSurahAudioStatusParams(
            reciterId: reciterId,
            surahNumber: surahNumber,
          ),
        );
      }

      // Update the status map
      currentSurahStatusMap['${reciterId}_$surahNumber'] = status;

      // Emit the loaded state with updated data
      emit(
        AudioManagementLoaded(
          surahStatusMap: currentSurahStatusMap,
          ayahAudiosMap: currentAyahAudiosMap,
        ),
      );
    } catch (e) {
      emit(
        AudioManagementError('Failed to refresh surah status: ${e.toString()}'),
      );
    }
  }

  /// Load ayah audios for a surah, in [mode] for this time or as set
  Future<void> loadAyahAudios(
    String reciterId,
    int surahNumber, {
    AudioMode? mode,
  }) async {
    try {
      final currentState = state;
      if (currentState is AudioManagementLoaded) {
        final ayahAudios = await getAyahAudiosUseCase(
          params: GetAyahAudiosParams(
            reciterId: reciterId,
            surahNumber: surahNumber,
            mode: mode,
          ),
        );

        // Preparing the files takes a moment: a download may have started.
        final latest = state;
        if (isClosed || latest is! AudioManagementLoaded) return;
        final updatedAyahAudiosMap = Map<String, List<AyahAudio>>.from(
          latest.ayahAudiosMap,
        );
        updatedAyahAudiosMap['${reciterId}_$surahNumber'] = ayahAudios;

        emit(latest.copyWith(ayahAudiosMap: updatedAyahAudiosMap));
      }
    } catch (e) {
      emit(AudioManagementError('Failed to load ayah audios: ${e.toString()}'));
    }
  }

  /// The files of a surah in [mode], for a use of its own such as a video: the
  /// players keep the files of the setting.
  Future<List<AyahAudio>> readAyahAudios(
    String reciterId,
    int surahNumber, {
    AudioMode? mode,
  }) => getAyahAudiosUseCase(
    params: GetAyahAudiosParams(
      reciterId: reciterId,
      surahNumber: surahNumber,
      mode: mode,
    ),
  );

  /// Play a specific ayah
  Future<void> playAyahAudio(AyahAudio ayahAudio, {String? surahName}) async {
    try {
      await audioPlayerService.playAyah(
        filePath: ayahAudio.localPath,
        surahNumber: ayahAudio.surahNumber,
        ayahNumber: ayahAudio.ayahNumber,
        reciterId: ayahAudio.reciterId,
        surahName: surahName,
      );
    } catch (e) {
      emit(AudioManagementError('Failed to play ayah audio: ${e.toString()}'));
    }
  }

  /// Play entire surah as playlist
  Future<void> playSurahPlaylist(
    String reciterId,
    int surahNumber, {
    String? surahName,
    int startAyahIndex = 0,
    AudioMode? mode,
  }) async {
    try {
      final currentState = state;
      if (currentState is AudioManagementLoaded) {
        final ayahAudios = currentState.getAyahAudios(reciterId, surahNumber);

        if (ayahAudios.isEmpty) {
          emit(
            const AudioManagementError('No audio files found for this surah'),
          );
          return;
        }

        final filePaths = ayahAudios.map((audio) => audio.localPath).toList();
        var ayahDurations = ayahAudios.map((audio) => audio.duration).toList();
        final hasMissingDurations = ayahDurations.any(
          (duration) => duration == null || duration.inMilliseconds <= 0,
        );

        // Warmup durations before playback so the UI has them immediately.
        if (hasMissingDurations) {
          try {
            await _audioRepository.warmUpAyahDurations(reciterId, surahNumber);
            final warmedAyahs = await _audioRepository.getAyahAudios(
              reciterId,
              surahNumber,
              mode: mode,
            );
            ayahDurations = warmedAyahs.map((audio) => audio.duration).toList();

            final currentState2 = state;
            if (currentState2 is AudioManagementLoaded) {
              final updatedMap = Map<String, List<AyahAudio>>.from(
                currentState2.ayahAudiosMap,
              );
              updatedMap['${reciterId}_$surahNumber'] = warmedAyahs;
              emit(currentState2.copyWith(ayahAudiosMap: updatedMap));
            }
          } catch (e) {
            log(
              'Pre-play warmup failed, continuing with partial durations: $e',
            );
          }
        }

        await audioPlayerService.playSurahPlaylist(
          filePaths: filePaths,
          surahNumber: surahNumber,
          reciterId: reciterId,
          surahName: surahName,
          ayahDurations: ayahDurations,
          startIndex: startAyahIndex,
        );
      }
    } catch (e) {
      emit(
        AudioManagementError('Failed to play surah playlist: ${e.toString()}'),
      );
    }
  }

  /// Check if surah is downloaded
  bool isSurahDownloaded(String reciterId, int surahNumber) {
    final currentState = state;
    if (currentState is AudioManagementLoaded) {
      final status = currentState.getSurahStatus(reciterId, surahNumber);
      return status?.isDownloaded ?? false;
    }
    if (currentState is AudioDownloadAlreadyInProgress) {
      final status = currentState.getSurahStatus(reciterId, surahNumber);
      return status?.isDownloaded ?? false;
    }
    return false;
  }

  /// Get surah audio status
  SurahAudioStatus? getSurahStatus(String reciterId, int surahNumber) {
    final currentState = state;
    if (currentState is AudioManagementLoaded) {
      return currentState.getSurahStatus(reciterId, surahNumber);
    }
    if (currentState is AudioDownloadAlreadyInProgress) {
      return currentState.getSurahStatus(reciterId, surahNumber);
    }
    return null;
  }

  /// Get ayah audios for a surah
  List<AyahAudio> getAyahAudios(String reciterId, int surahNumber) {
    final currentState = state;
    if (currentState is AudioManagementLoaded) {
      return currentState.getAyahAudios(reciterId, surahNumber);
    }
    if (currentState is AudioDownloadAlreadyInProgress) {
      return currentState.getAyahAudios(reciterId, surahNumber);
    }
    return [];
  }
}
