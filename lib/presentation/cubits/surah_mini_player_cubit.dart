import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../core/services/audio_player_service.dart';
import '../../core/services/listening_service.dart';
import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/ayah_audio.dart';
import '../../domain/entities/ayah_range.dart';
import '../../domain/repositories/audio_repository.dart';
import '../../domain/entities/arriving_audio.dart';
import '../../domain/repositories/download_repository.dart';
import 'quran_settings_cubit.dart';

enum SurahMiniPlayerUiState { hidden, collapsed, expanded, fullscreen }

enum AyahRangePlaybackResult {
  started,

  /// The audio of at least one verse of the range is not on the device.
  audioMissing,

  /// Another playback request started while the range was loading.
  superseded,
}

class SurahMiniPlayerState extends Equatable {
  final SurahMiniPlayerUiState uiState;
  final String? reciterId;
  final int? surahNumber;
  final String? surahName;

  /// The verse being heard: 0 for the introduction of a surah.
  final int? verseNumber;
  final List<int> downloadedQueue;
  final AudioPlayerState playerState;
  final Duration position;
  final Duration? duration;
  final bool isSeekReady;

  /// What is heard, whatever the setting says.
  final AudioMode mode;
  final PlaybackMode playbackMode;
  final int shuffleHistoryDepth;

  /// Set while verses of this surah are missing.
  final ListeningStatus? listening;

  const SurahMiniPlayerState({
    this.uiState = SurahMiniPlayerUiState.hidden,
    this.reciterId,
    this.surahNumber,
    this.surahName,
    this.verseNumber,
    this.downloadedQueue = const [],
    this.playerState = AudioPlayerState.idle,
    this.position = Duration.zero,
    this.duration,
    this.isSeekReady = false,
    this.mode = AudioMode.arabicAndWolof,
    this.playbackMode = PlaybackMode.off,
    this.shuffleHistoryDepth = 0,
    this.listening,
  });

  bool get hasActiveSurah => reciterId != null && surahNumber != null;

  int get currentQueueIndex {
    if (surahNumber == null) {
      return -1;
    }
    return downloadedQueue.indexOf(surahNumber!);
  }

  bool get canGoPrevious {
    if (!hasActiveSurah || currentQueueIndex < 0) {
      return false;
    }
    switch (playbackMode) {
      case PlaybackMode.shuffle:
        return shuffleHistoryDepth > 0;
      case PlaybackMode.repeatAll:
        return downloadedQueue.isNotEmpty;
      case PlaybackMode.off:
      case PlaybackMode.repeatOne:
        return currentQueueIndex > 0;
    }
  }

  bool get canGoNext {
    if (!hasActiveSurah || currentQueueIndex < 0) {
      return false;
    }
    switch (playbackMode) {
      case PlaybackMode.shuffle:
      case PlaybackMode.repeatAll:
        return downloadedQueue.isNotEmpty;
      case PlaybackMode.off:
      case PlaybackMode.repeatOne:
        return currentQueueIndex < downloadedQueue.length - 1;
    }
  }

  SurahMiniPlayerState copyWith({
    SurahMiniPlayerUiState? uiState,
    String? reciterId,
    int? surahNumber,
    String? surahName,
    int? verseNumber,
    List<int>? downloadedQueue,
    AudioPlayerState? playerState,
    Duration? position,
    Duration? duration,
    bool clearDuration = false,
    bool? isSeekReady,
    AudioMode? mode,
    PlaybackMode? playbackMode,
    int? shuffleHistoryDepth,
    ListeningStatus? Function()? listening,
    bool clearTrack = false,
  }) {
    return SurahMiniPlayerState(
      uiState: uiState ?? this.uiState,
      reciterId: clearTrack ? null : (reciterId ?? this.reciterId),
      surahNumber: clearTrack ? null : (surahNumber ?? this.surahNumber),
      surahName: clearTrack ? null : (surahName ?? this.surahName),
      verseNumber: clearTrack ? null : (verseNumber ?? this.verseNumber),
      downloadedQueue: downloadedQueue ?? this.downloadedQueue,
      playerState: playerState ?? this.playerState,
      position: position ?? this.position,
      duration: clearDuration ? null : (duration ?? this.duration),
      isSeekReady: isSeekReady ?? this.isSeekReady,
      mode: mode ?? this.mode,
      playbackMode: playbackMode ?? this.playbackMode,
      shuffleHistoryDepth: shuffleHistoryDepth ?? this.shuffleHistoryDepth,
      listening: listening == null ? this.listening : listening(),
    );
  }

  @override
  List<Object?> get props => [
    uiState,
    reciterId,
    surahNumber,
    surahName,
    verseNumber,
    downloadedQueue,
    playerState,
    position,
    duration,
    isSeekReady,
    mode,
    playbackMode,
    shuffleHistoryDepth,
    listening,
  ];
}

class SurahMiniPlayerCubit extends Cubit<SurahMiniPlayerState> {
  final AudioPlayerService _audioPlayerService;
  final DownloadRepository _downloadRepository;
  final AudioRepository _audioRepository;

  /// Plays what is not on the phone yet. Without it, or once it is closed from
  /// a distance, a surah must be downloaded first.
  final ListeningService? _listening;

  StreamSubscription<ListeningStatus?>? _listeningSub;
  StreamSubscription<PlayingAudioInfo?>? _audioSub;
  StreamSubscription<AudioPlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _globalPositionSub;
  StreamSubscription<Duration?>? _globalDurationSub;
  StreamSubscription<bool>? _seekReadySub;
  StreamSubscription<PlaybackMode>? _playbackModeSub;
  StreamSubscription<PlaybackCompletedEvent>? _playbackCompletedSub;
  StreamSubscription<QueuedSurahChange>? _queuedSurahPlayingSub;
  final int Function(int max) _nextRandomInt;
  final List<int> _shuffleHistory = <int>[];
  bool _isAdvancingQueue = false;
  int _navigationToken = 0;
  bool _isTopUpInFlight = false;

  /// Changes when the files of the verses are not the same any more.
  int _filesVersion = 0;

  SurahMiniPlayerCubit({
    required AudioPlayerService audioPlayerService,
    required DownloadRepository downloadRepository,
    required AudioRepository audioRepository,
    ListeningService? listening,
    int Function(int max)? randomIndexGenerator,
  }) : _audioPlayerService = audioPlayerService,
       _downloadRepository = downloadRepository,
       _audioRepository = audioRepository,
       _listening = listening,
       _nextRandomInt = randomIndexGenerator ?? Random().nextInt,
       super(
         SurahMiniPlayerState(
           playerState: audioPlayerService.currentPlayerState,
           position: audioPlayerService.currentSurahGlobalPosition,
           duration: audioPlayerService.currentSurahGlobalDuration,
           isSeekReady: audioPlayerService.isSurahSeekReady,
           playbackMode: audioPlayerService.currentPlaybackMode,
         ),
       ) {
    _audioPlayerService.configureChapterNavigation(
      onNextChapter: playNextSurah,
      onPreviousChapter: playPreviousSurah,
      canGoNextChapter: () => state.canGoNext,
      canGoPreviousChapter: () => state.canGoPrevious,
    );
    _listenToPlayerStreams();
  }

  void _listenToPlayerStreams() {
    _audioSub = _audioPlayerService.currentAudio.listen(_handleCurrentAudio);
    _listeningSub = _listening?.status.listen((status) {
      final wasMissing = state.listening != null;
      emit(state.copyWith(listening: () => status));
      // The surah may be whole now: it joins the others, and may be followed.
      final reciterId = state.reciterId;
      if (wasMissing && status == null && reciterId != null) {
        unawaited(refreshQueueForReciter(reciterId));
      }
    });
    _playerStateSub = _audioPlayerService.playerState.listen((playerState) {
      if (_isAdvancingQueue &&
          (playerState == AudioPlayerState.stopped ||
              playerState == AudioPlayerState.idle)) {
        return;
      }
      if ((playerState == AudioPlayerState.stopped ||
              playerState == AudioPlayerState.idle) &&
          _audioPlayerService.currentPlayingAudio == null &&
          state.hasActiveSurah) {
        _clearShuffleHistory();
        emit(
          state.copyWith(
            uiState: SurahMiniPlayerUiState.hidden,
            playerState: playerState,
            clearTrack: true,
            position: Duration.zero,
            clearDuration: true,
            shuffleHistoryDepth: 0,
          ),
        );
        return;
      }
      emit(state.copyWith(playerState: playerState));
    });
    _globalPositionSub = _audioPlayerService.surahGlobalPosition.listen((
      position,
    ) {
      emit(state.copyWith(position: position));
    });
    _globalDurationSub = _audioPlayerService.surahGlobalDuration.listen((
      duration,
    ) {
      emit(state.copyWith(duration: duration));
    });
    _seekReadySub = _audioPlayerService.surahSeekReady.listen((isSeekReady) {
      emit(state.copyWith(isSeekReady: isSeekReady));
    });
    _playbackModeSub = _audioPlayerService.playbackMode.listen((playbackMode) {
      emit(state.copyWith(playbackMode: playbackMode));
      // Switching to a looping/random mode mid-playback means we suddenly need
      // a queued surah ahead; switching back to off/repeatOne doesn't undo a
      // surah we already appended (it will just play and stop at the end).
      if (playbackMode == PlaybackMode.repeatAll ||
          playbackMode == PlaybackMode.shuffle) {
        unawaited(_topUpQueueIfNeeded());
      }
    });
    _playbackCompletedSub = _audioPlayerService.playbackCompleted.listen(
      handlePlaybackCompleted,
    );
    _queuedSurahPlayingSub = _audioPlayerService.queuedSurahPlaying.listen((
      change,
    ) {
      // In shuffle mode, gapless auto-advances do not emit playbackCompleted.
      // Record history on the actual segment transition (from -> to).
      if (state.playbackMode == PlaybackMode.shuffle) {
        final fromSurah = change.fromSurahNumber;
        if (fromSurah != null && fromSurah != change.surahNumber) {
          _shuffleHistory.add(fromSurah);
          _syncShuffleHistoryDepth();
        }
      }

      // The player just transitioned (gaplessly) into the next surah we had
      // queued. Top up the queue again so the *next* surah is ready before
      // this one ends — this is what keeps iOS background audio alive.
      unawaited(_topUpQueueIfNeeded());
    });
  }

  Future<void> _handleCurrentAudio(PlayingAudioInfo? audioInfo) async {
    if (audioInfo == null) {
      if (_isAdvancingQueue) {
        return;
      }
      final currentPlayerState = _audioPlayerService.currentPlayerState;
      final hasTransientPlaybackState =
          currentPlayerState == AudioPlayerState.playing ||
          currentPlayerState == AudioPlayerState.loading ||
          currentPlayerState == AudioPlayerState.paused;

      // Guard against transient null emissions from the player while playback
      // is still active (or paused) to prevent fullscreen from being dismissed.
      if (hasTransientPlaybackState && state.hasActiveSurah) {
        return;
      }
      _clearShuffleHistory();
      emit(
        state.copyWith(
          uiState: SurahMiniPlayerUiState.hidden,
          clearTrack: true,
          position: Duration.zero,
          clearDuration: true,
          shuffleHistoryDepth: 0,
        ),
      );
      return;
    }

    if (!audioInfo.isPlaylist) {
      if (_isAdvancingQueue) {
        return;
      }
      _clearShuffleHistory();
      emit(
        state.copyWith(
          uiState: SurahMiniPlayerUiState.hidden,
          clearTrack: true,
          position: Duration.zero,
          clearDuration: true,
          shuffleHistoryDepth: 0,
        ),
      );
      return;
    }

    _isAdvancingQueue = false;

    final resolvedName =
        audioInfo.surahName ?? quran.getSurahNameEnglish(audioInfo.surahNumber);
    final nextUiState = state.uiState == SurahMiniPlayerUiState.hidden
        ? SurahMiniPlayerUiState.collapsed
        : state.uiState;

    emit(
      state.copyWith(
        uiState: nextUiState,
        reciterId: audioInfo.reciterId,
        surahNumber: audioInfo.surahNumber,
        surahName: resolvedName,
        verseNumber: audioInfo.verseNumber,
        mode: audioInfo.mode,
        shuffleHistoryDepth: _shuffleHistory.length,
      ),
    );

    await refreshQueueForReciter(audioInfo.reciterId);
    // A surah whose verses were still coming when it started has nothing
    // behind it yet.
    if (_listening != null && !isClosed) await _topUpQueueIfNeeded();
  }

  Future<void> attachToCurrentPlayback({
    bool expanded = true,
    bool resetShuffleHistory = false,
  }) async {
    final current = _audioPlayerService.currentPlayingAudio;
    if (current == null || !current.isPlaylist) {
      return;
    }

    if (resetShuffleHistory) {
      _clearShuffleHistory();
    }

    final resolvedName =
        current.surahName ?? quran.getSurahNameEnglish(current.surahNumber);
    emit(
      state.copyWith(
        uiState: expanded
            ? SurahMiniPlayerUiState.expanded
            : SurahMiniPlayerUiState.collapsed,
        reciterId: current.reciterId,
        surahNumber: current.surahNumber,
        surahName: resolvedName,
        verseNumber: current.verseNumber,
        mode: current.mode,
        shuffleHistoryDepth: _shuffleHistory.length,
      ),
    );

    await refreshQueueForReciter(current.reciterId);
  }

  void expand() {
    if (!state.hasActiveSurah) {
      return;
    }
    emit(state.copyWith(uiState: SurahMiniPlayerUiState.expanded));
  }

  void collapse() {
    if (!state.hasActiveSurah) {
      return;
    }
    emit(state.copyWith(uiState: SurahMiniPlayerUiState.collapsed));
  }

  void openFullscreen() {
    if (!state.hasActiveSurah) return;
    emit(state.copyWith(uiState: SurahMiniPlayerUiState.fullscreen));
  }

  void closeFullscreen() {
    if (!state.hasActiveSurah) return;
    emit(state.copyWith(uiState: SurahMiniPlayerUiState.expanded));
  }

  Future<void> closePlayer() async {
    _clearShuffleHistory();
    await _audioPlayerService.stop();
    emit(
      state.copyWith(
        uiState: SurahMiniPlayerUiState.hidden,
        clearTrack: true,
        position: Duration.zero,
        clearDuration: true,
        shuffleHistoryDepth: 0,
      ),
    );
  }

  Future<void> togglePlayPause() async {
    switch (state.playerState) {
      case AudioPlayerState.playing:
        await _audioPlayerService.pause();
        break;
      case AudioPlayerState.loading:
        // Waiting for a verse that is still coming, it loads nothing yet.
        if (_audioPlayerService.isWaitingForVerse) {
          await _audioPlayerService.pause();
        }
        // Calling pause() while just_audio is loading a source interrupts the
        // platform activation and throws "Loading interrupted". Ignore the tap.
        break;
      case AudioPlayerState.paused:
      case AudioPlayerState.stopped:
      case AudioPlayerState.idle:
      case AudioPlayerState.error:
        await _audioPlayerService.resume();
        break;
    }
  }

  Future<void> seek(Duration position) async {
    await _audioPlayerService.seekWithinSurah(position);
  }

  Future<void> seekBySeconds(int seconds) async {
    await _audioPlayerService.seekBy(Duration(seconds: seconds));
  }

  Future<void> cyclePlaybackMode() async {
    await _audioPlayerService.cyclePlaybackMode();
  }

  /// What is heard of the reciter changed: the verse being heard starts again
  /// in the new way, if its files are there. Also for a verse played alone,
  /// without this player.
  Future<void> reloadAudio() async {
    _filesVersion++;
    try {
      final listening = _listening;
      if (listening == null) {
        await _audioPlayerService.reloadFiles(_ayahsWithDurations);
      } else {
        await listening.reload(_ayahsWithDurations);
      }
    } catch (_) {
      // The load was replaced by a newer one.
    }
    final reciterId = state.reciterId;
    if (isClosed) return;
    // Other surahs are complete in the new way.
    if (reciterId != null) await refreshQueueForReciter(reciterId);
    if (!isClosed) unawaited(_topUpQueueIfNeeded());
  }

  Future<List<AyahAudio>> _ayahsWithDurations(
    String reciterId,
    int surahNumber,
  ) async {
    final audios = await _audioRepository.getAyahAudios(reciterId, surahNumber);
    final isComplete = audios.every(
      (audio) => (audio.duration?.inMilliseconds ?? 0) > 0,
    );
    if (isComplete) return audios;
    try {
      await _audioRepository.warmUpAyahDurations(reciterId, surahNumber);
      return await _audioRepository.getAyahAudios(reciterId, surahNumber);
    } catch (_) {
      return audios; // The progress bar waits for the player's own durations.
    }
  }

  Future<void> refreshQueueForReciter(String reciterId) async {
    final downloaded = await _downloadRepository.getDownloadedSurahs(reciterId);
    final fetched =
        await _listening?.completeSurahs(reciterId) ?? const <int>{};
    if (isClosed) return;
    final queue = <int>{
      ...fetched,
      // Its missing verses are on their way.
      if (state.listening?.reciterId == reciterId)
        ?state.listening?.surahNumber,
      for (final item in downloaded)
        if (item.isComplete ||
            // Heard in Arabic this time.
            item.isWolofMissing &&
                item.surahNumber == state.surahNumber &&
                reciterId == state.reciterId)
          item.surahNumber,
    }.toList()..sort();

    emit(
      state.copyWith(
        downloadedQueue: queue,
        shuffleHistoryDepth: _shuffleHistory.length,
      ),
    );
  }

  Future<void> playPreviousSurah() async {
    if (!state.canGoPrevious) {
      return;
    }

    switch (state.playbackMode) {
      case PlaybackMode.shuffle:
        await _playPreviousShuffledSurah();
        return;
      case PlaybackMode.repeatAll:
        await _playLinearSurah(forward: false, wrap: true);
        return;
      case PlaybackMode.off:
      case PlaybackMode.repeatOne:
        await _playLinearSurah(forward: false, wrap: false);
        return;
    }
  }

  Future<void> playNextSurah() async {
    if (!state.canGoNext) {
      return;
    }

    switch (state.playbackMode) {
      case PlaybackMode.shuffle:
        await _playNextShuffledSurah(recordHistory: true);
        return;
      case PlaybackMode.repeatAll:
        await _playLinearSurah(forward: true, wrap: true);
        return;
      case PlaybackMode.off:
      case PlaybackMode.repeatOne:
        await _playLinearSurah(forward: true, wrap: false);
        return;
    }
  }

  Future<void> handlePlaybackCompleted(PlaybackCompletedEvent event) async {
    if (!event.audioInfo.isPlaylist ||
        state.reciterId != event.audioInfo.reciterId ||
        state.surahNumber != event.audioInfo.surahNumber) {
      return;
    }

    switch (event.playbackMode) {
      case PlaybackMode.repeatAll:
        await _playLinearSurah(forward: true, wrap: true, isQueueAdvance: true);
        return;
      case PlaybackMode.shuffle:
        await _playNextShuffledSurah(recordHistory: true, isQueueAdvance: true);
        return;
      case PlaybackMode.off:
      case PlaybackMode.repeatOne:
        return;
    }
  }

  static int? computeLinearQueueTarget({
    required int currentIndex,
    required int queueLength,
    required bool forward,
    required bool wrap,
  }) {
    if (queueLength <= 0 || currentIndex < 0 || currentIndex >= queueLength) {
      return null;
    }

    final candidate = forward ? currentIndex + 1 : currentIndex - 1;
    if (candidate >= 0 && candidate < queueLength) {
      return candidate;
    }
    if (!wrap) {
      return null;
    }
    return forward ? 0 : queueLength - 1;
  }

  static int? selectShuffleTarget({
    required List<int> queue,
    required int currentSurah,
    required int Function(int max) nextInt,
  }) {
    if (queue.isEmpty) {
      return null;
    }

    final candidates = queue.where((surah) => surah != currentSurah).toList();
    if (candidates.isEmpty) {
      return queue.first;
    }
    return candidates[nextInt(candidates.length)];
  }

  /// A surah that plays again keeps the way it is heard now, which may be for
  /// this time only. The others follow the setting.
  AudioMode? _modeFor(int surahNumber) =>
      surahNumber == state.surahNumber ? state.mode : null;

  Future<void> playSurahFromQueue(
    int surahNumber, {
    bool resetShuffleHistory = false,
    bool isQueueAdvance = false,
  }) async {
    // Capture a token so that if another navigation starts while this one is
    // awaiting I/O, the older call detects it has been superseded and exits
    // before touching the audio player. This prevents concurrent stop/load
    // calls that cause the MediaCodec dead-thread crash on Android.
    final myToken = ++_navigationToken;

    final reciterId = state.reciterId;
    if (reciterId == null) {
      return;
    }

    final targetUiState = state.uiState == SurahMiniPlayerUiState.hidden
        ? SurahMiniPlayerUiState.expanded
        : state.uiState;

    if (resetShuffleHistory) {
      _clearShuffleHistory();
    }
    if (isQueueAdvance) {
      _beginQueueAdvance();
    }

    try {
      final translation = await QuranSettingsCubit.getCurrentTranslation();
      final localizedSurahName = QuranSettingsCubit.getSurahNameInTranslation(
        surahNumber,
        translation,
      );
      final mode = _modeFor(surahNumber);
      final ayahAudios = await _audioRepository.getAyahAudios(
        reciterId,
        surahNumber,
        mode: mode,
      );
      if (myToken != _navigationToken) {
        if (isQueueAdvance) _isAdvancingQueue = false;
        return;
      }
      if (ayahAudios.isEmpty) {
        if (isQueueAdvance) {
          _isAdvancingQueue = false;
        }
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
          if (myToken != _navigationToken) {
            if (isQueueAdvance) _isAdvancingQueue = false;
            return;
          }
          final warmedAyahs = await _audioRepository.getAyahAudios(
            reciterId,
            surahNumber,
            mode: mode,
          );
          if (myToken != _navigationToken) {
            if (isQueueAdvance) _isAdvancingQueue = false;
            return;
          }
          ayahDurations = warmedAyahs.map((audio) => audio.duration).toList();
        } catch (_) {
          // Continue with partial durations.
          if (myToken != _navigationToken) {
            if (isQueueAdvance) _isAdvancingQueue = false;
            return;
          }
        }
      }

      await _audioPlayerService.playSurahPlaylist(
        filePaths: filePaths,
        surahNumber: surahNumber,
        reciterId: reciterId,
        surahName: localizedSurahName,
        ayahDurations: ayahDurations,
        startIndex: 0,
      );

      // Do not override playerState here — the service streams already emitted
      // the correct state (playing/loading) during playSurahPlaylist. Emitting
      // loading again would permanently stick the cubit at loading even though
      // audio has already started playing.
      emit(
        state.copyWith(
          uiState: targetUiState,
          surahNumber: surahNumber,
          surahName: localizedSurahName,
          shuffleHistoryDepth: _shuffleHistory.length,
        ),
      );

      // With the new surah playing, prepare the *next* one ahead of time so
      // the player can transition gaplessly when this surah ends. iOS will
      // suspend the app the moment audio actually stops in background, so we
      // can't rely on completion → fetch → setAudioSource — we must already
      // have the next ayah ready inside the active source.
      unawaited(_topUpQueueIfNeeded());
    } catch (_) {
      _isAdvancingQueue = false;
      rethrow;
    }
  }

  /// Surahs of [range] whose audio is not fully downloaded for [reciterId].
  Future<List<int>> missingSurahsForRange({
    required String reciterId,
    required AyahRange range,
  }) async {
    final downloaded = await _downloadRepository.getDownloadedSurahs(reciterId);
    final complete = downloaded
        .where((item) => item.isComplete)
        .map((item) => item.surahNumber)
        .toSet();
    return range.surahNumbers
        .where((surahNumber) => !complete.contains(surahNumber))
        .toList();
  }

  /// Whether what is not on the phone is heard without downloading it first.
  bool get listensAtOnce => _listening?.isOn ?? false;

  /// The page of this surah was opened: it may be heard soon.
  void prepareSurah(String reciterId, int surahNumber) =>
      _listening?.prepare(reciterId, surahNumber);

  /// The reciter and the surah about to be heard.
  ValueListenable<(String, int)?> get opening =>
      _listening?.opening ?? _neverOpening;
  static final ValueNotifier<(String, int)?> _neverOpening = ValueNotifier(
    null,
  );

  /// Why what is heard could not change with the setting.
  Stream<FetchBlock> get listeningFailures =>
      _listening?.failures ?? const Stream.empty();

  Future<void> acceptMobileData() async => _listening?.acceptMobileData();

  void retryListening() => _listening?.retry();

  /// Plays a whole surah, whatever of it is on the phone. Throws a
  /// [FetchException] when nothing can be heard.
  Future<void> listenToSurah({
    required String reciterId,
    required int surahNumber,
    required String surahName,
    bool expanded = false,
    AskMobileData? ask,
  }) async {
    final isPlayed = await _listening!.playSurah(
      reciterId: reciterId,
      surahNumber: surahNumber,
      surahName: surahName,
      ask: ask,
    );
    if (!isPlayed || isClosed) return;
    await attachToCurrentPlayback(
      expanded: expanded,
      resetShuffleHistory: true,
    );
  }

  /// The files of these verses, once they are all there. Null when the person
  /// refused or gave up. Throws a [FetchException] when they cannot come.
  Future<List<AyahAudio>?> fetchVerses(
    String reciterId,
    int surahNumber,
    Set<int> ayahs, {
    AudioMode? mode,
    AskMobileData? ask,
    void Function(double progress)? onProgress,
    Future<void>? cancelled,
  }) => _listening!.versesOf(
    reciterId,
    {surahNumber: ayahs},
    mode: mode,
    ask: ask,
    onProgress: onProgress,
    cancelled: cancelled,
  );

  /// The verses that are on the phone, even when others are missing.
  Future<List<AyahAudio>> versesThere(
    String reciterId,
    int surahNumber, {
    AudioMode? mode,
  }) => _listening!.versesThere(reciterId, surahNumber, mode: mode);

  /// Plays the verses of [range] that may not be on the phone yet: as they
  /// come when they are all in one surah, once they are there otherwise.
  ///
  /// Throws a [FetchException] when they cannot come.
  Future<AyahRangePlaybackResult> listenToRange({
    required String reciterId,
    required AyahRange range,
    AskMobileData? ask,
    void Function(double progress)? onProgress,
    Future<void>? cancelled,
  }) async {
    final listening = _listening!;
    final ayahs = {
      for (final surah in range.surahNumbers)
        surah: {
          for (
            var ayah = range.firstAyahIn(surah);
            ayah <=
                range.lastAyahIn(surah, verseCount: quran.getVerseCount(surah));
            ayah++
          )
            ayah,
        },
    };
    if (ayahs.length > 1) {
      final files = await listening.versesOf(
        reciterId,
        ayahs,
        ask: ask,
        onProgress: onProgress,
        cancelled: cancelled,
      );
      if (files == null) return AyahRangePlaybackResult.superseded;
      return playAyahRange(
        reciterId: reciterId,
        range: range,
        audiosOf: (surah) => [
          for (final audio in files)
            if (audio.surahNumber == surah) audio,
        ],
      );
    }

    final translation = await QuranSettingsCubit.getCurrentTranslation();
    final MapEntry(key: surah, value: verses) = ayahs.entries.single;
    final isPlayed = await listening.playSurah(
      reciterId: reciterId,
      surahNumber: surah,
      ayahs: verses,
      surahName: QuranSettingsCubit.getSurahNameInTranslation(
        surah,
        translation,
      ),
      ask: ask,
    );
    if (!isPlayed) return AyahRangePlaybackResult.superseded;
    await attachToCurrentPlayback(expanded: false, resetShuffleHistory: true);
    return AyahRangePlaybackResult.started;
  }

  /// Play the verses of [range] with [reciterId] through the mini player.
  /// Every surah of the range must already be downloaded, unless [audiosOf]
  /// gives its verses. With [mode], what is heard differs from the setting for
  /// this time.
  Future<AyahRangePlaybackResult> playAyahRange({
    required String reciterId,
    required AyahRange range,
    AudioMode? mode,
    List<AyahAudio> Function(int surahNumber)? audiosOf,
  }) async {
    assert(range.isValid, 'Invalid verse range: $range');
    final myToken = ++_navigationToken;
    final translation = await QuranSettingsCubit.getCurrentTranslation();
    final segments = <AyahRangeSegment>[];

    for (final surahNumber in range.surahNumbers) {
      final firstAyah = range.firstAyahIn(surahNumber);
      final lastAyah = range.lastAyahIn(
        surahNumber,
        verseCount: quran.getVerseCount(surahNumber),
      );

      var selected = _ayahsBetween(
        audiosOf?.call(surahNumber) ??
            await _audioRepository.getAyahAudios(
              reciterId,
              surahNumber,
              mode: mode,
            ),
        firstAyah,
        lastAyah,
      );
      if (myToken != _navigationToken) {
        return AyahRangePlaybackResult.superseded;
      }
      if (selected.length != lastAyah - firstAyah + 1) {
        return AyahRangePlaybackResult.audioMissing;
      }

      final hasMissingDurations = selected.any(
        (audio) =>
            audio.duration == null || audio.duration!.inMilliseconds <= 0,
      );
      if (hasMissingDurations) {
        try {
          await _audioRepository.warmUpAyahDurations(reciterId, surahNumber);
          final warmed = _ayahsBetween(
            await _audioRepository.getAyahAudios(
              reciterId,
              surahNumber,
              mode: mode,
            ),
            firstAyah,
            lastAyah,
          );
          if (warmed.length == selected.length) {
            selected = warmed;
          }
        } catch (_) {
          // Continue with partial durations.
        }
        if (myToken != _navigationToken) {
          return AyahRangePlaybackResult.superseded;
        }
      }

      segments.add(
        AyahRangeSegment(
          surahNumber: surahNumber,
          firstAyahNumber: firstAyah,
          filePaths: selected.map((audio) => audio.localPath).toList(),
          ayahDurations: selected.map((audio) => audio.duration).toList(),
          surahName: QuranSettingsCubit.getSurahNameInTranslation(
            surahNumber,
            translation,
          ),
        ),
      );
    }

    await _audioPlayerService.playAyahRange(
      segments: segments,
      reciterId: reciterId,
    );
    await attachToCurrentPlayback(expanded: false, resetShuffleHistory: true);
    return AyahRangePlaybackResult.started;
  }

  static List<AyahAudio> _ayahsBetween(
    List<AyahAudio> ayahAudios,
    int firstAyah,
    int lastAyah,
  ) {
    return ayahAudios
        .where(
          (audio) =>
              audio.ayahNumber >= firstAyah && audio.ayahNumber <= lastAyah,
        )
        .toList()
      ..sort((a, b) => a.ayahNumber.compareTo(b.ayahNumber));
  }

  /// Compute the surah that should play after [currentSurahNumber] given the
  /// current playback mode, or `null` if nothing should be queued (off /
  /// repeatOne / empty queue).
  int? _nextSurahForQueue(int currentSurahNumber) {
    final queue = state.downloadedQueue;
    if (queue.isEmpty) return null;
    final currentIdx = queue.indexOf(currentSurahNumber);
    if (currentIdx < 0) return null;

    switch (state.playbackMode) {
      case PlaybackMode.repeatAll:
        final nextIdx = computeLinearQueueTarget(
          currentIndex: currentIdx,
          queueLength: queue.length,
          forward: true,
          wrap: true,
        );
        if (nextIdx == null) return null;
        return queue[nextIdx];
      case PlaybackMode.shuffle:
        return selectShuffleTarget(
          queue: queue,
          currentSurah: currentSurahNumber,
          nextInt: _nextRandomInt,
        );
      case PlaybackMode.off:
      case PlaybackMode.repeatOne:
        return null;
    }
  }

  /// Ensure the surah after the currently playing one is appended to the
  /// active ConcatenatingAudioSource. Safe to call repeatedly — the service
  /// dedupes if the same surah is already queued ahead.
  Future<void> _topUpQueueIfNeeded() async {
    if (_isTopUpInFlight) return;
    // A verse range ends on its own last verse; never chain a surah after it.
    if (_audioPlayerService.isPlayingRange) return;
    final reciterId = state.reciterId;
    final currentSurah = state.surahNumber;
    if (reciterId == null || currentSurah == null) return;
    if (_audioPlayerService.hasQueuedSurahAhead) return;
    // Its last verses come first: tried again at the next verse.
    if (!_audioPlayerService.holdsSurahEnd) return;

    final nextSurahNumber = _nextSurahForQueue(currentSurah);
    if (nextSurahNumber == null) return;

    _isTopUpInFlight = true;
    final filesVersion = _filesVersion;
    final mode = _modeFor(nextSurahNumber);
    try {
      var ayahAudios = await _audioRepository.getAyahAudios(
        reciterId,
        nextSurahNumber,
        mode: mode,
      );
      if (ayahAudios.isEmpty) return;

      // Warm up durations *before* appending so the seeker has a valid total
      // duration the moment the player crosses into this segment. Without
      // this, the cached durations passed to appendSurahToQueue contain nulls,
      // computeTotalDuration returns null, and the seeker stays disabled even
      // while audio plays correctly.
      var ayahDurations = ayahAudios.map((audio) => audio.duration).toList();
      final hasMissingDurations = ayahDurations.any(
        (duration) => duration == null || duration.inMilliseconds <= 0,
      );
      if (hasMissingDurations) {
        try {
          await _audioRepository.warmUpAyahDurations(
            reciterId,
            nextSurahNumber,
          );
          final warmedAyahs = await _audioRepository.getAyahAudios(
            reciterId,
            nextSurahNumber,
            mode: mode,
          );
          if (warmedAyahs.isNotEmpty) {
            ayahAudios = warmedAyahs;
            ayahDurations = warmedAyahs.map((audio) => audio.duration).toList();
          }
        } catch (_) {
          // Fall through with whatever durations we have.
        }
      }

      if (state.reciterId != reciterId ||
          state.surahNumber != currentSurah ||
          filesVersion != _filesVersion ||
          _audioPlayerService.hasQueuedSurahAhead) {
        // The player's state changed while we were fetching; another top-up
        // will run on the new state if needed.
        return;
      }
      final translation = await QuranSettingsCubit.getCurrentTranslation();
      final localizedSurahName = QuranSettingsCubit.getSurahNameInTranslation(
        nextSurahNumber,
        translation,
      );
      await _audioPlayerService.appendSurahToQueue(
        filePaths: ayahAudios.map((audio) => audio.localPath).toList(),
        surahNumber: nextSurahNumber,
        reciterId: reciterId,
        surahName: localizedSurahName,
        ayahDurations: ayahDurations,
      );
    } catch (_) {
      // Best-effort; if queuing fails we'll fall back to handlePlaybackCompleted.
    } finally {
      _isTopUpInFlight = false;
    }
    if (filesVersion != _filesVersion && !isClosed) await _topUpQueueIfNeeded();
  }

  Future<void> _playLinearSurah({
    required bool forward,
    required bool wrap,
    bool isQueueAdvance = false,
  }) async {
    final targetIndex = computeLinearQueueTarget(
      currentIndex: state.currentQueueIndex,
      queueLength: state.downloadedQueue.length,
      forward: forward,
      wrap: wrap,
    );
    if (targetIndex == null) {
      if (isQueueAdvance) {
        _isAdvancingQueue = false;
        await _audioPlayerService.stop();
      }
      return;
    }
    await playSurahFromQueue(
      state.downloadedQueue[targetIndex],
      isQueueAdvance: isQueueAdvance,
    );
  }

  Future<void> _playNextShuffledSurah({
    required bool recordHistory,
    bool isQueueAdvance = false,
  }) async {
    final currentSurah = state.surahNumber;
    if (currentSurah == null || state.downloadedQueue.isEmpty) {
      if (isQueueAdvance) {
        _isAdvancingQueue = false;
        await _audioPlayerService.stop();
      }
      return;
    }

    final target = selectShuffleTarget(
      queue: state.downloadedQueue,
      currentSurah: currentSurah,
      nextInt: _nextRandomInt,
    );
    if (target == null) {
      if (isQueueAdvance) {
        _isAdvancingQueue = false;
        await _audioPlayerService.stop();
      }
      return;
    }

    if (recordHistory) {
      _shuffleHistory.add(currentSurah);
      _syncShuffleHistoryDepth();
    }

    await playSurahFromQueue(target, isQueueAdvance: isQueueAdvance);
  }

  Future<void> _playPreviousShuffledSurah() async {
    if (_shuffleHistory.isEmpty) {
      return;
    }

    final target = _shuffleHistory.removeLast();
    _syncShuffleHistoryDepth();
    await playSurahFromQueue(target, isQueueAdvance: true);
  }

  void _beginQueueAdvance() {
    _isAdvancingQueue = true;
    emit(state.copyWith(playerState: AudioPlayerState.loading));
  }

  void _clearShuffleHistory() {
    _shuffleHistory.clear();
  }

  void _syncShuffleHistoryDepth() {
    emit(state.copyWith(shuffleHistoryDepth: _shuffleHistory.length));
  }

  @override
  Future<void> close() async {
    _audioPlayerService.clearChapterNavigation();
    await _audioSub?.cancel();
    await _listeningSub?.cancel();
    await _playerStateSub?.cancel();
    await _globalPositionSub?.cancel();
    await _globalDurationSub?.cancel();
    await _seekReadySub?.cancel();
    await _playbackModeSub?.cancel();
    await _playbackCompletedSub?.cancel();
    await _queuedSurahPlayingSub?.cancel();
    return super.close();
  }
}
