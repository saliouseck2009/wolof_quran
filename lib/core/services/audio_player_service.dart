import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:io' show File;

import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/ayah_audio.dart';
import 'arriving_surah.dart';
import 'verse_completion.dart';

/// Enum for audio player state
enum AudioPlayerState { idle, loading, playing, paused, stopped, error }

enum PlaybackMode { off, repeatOne, repeatAll, shuffle }

extension PlaybackModeX on PlaybackMode {
  String get prefsValue {
    switch (this) {
      case PlaybackMode.off:
        return 'off';
      case PlaybackMode.repeatOne:
        return 'repeat_one';
      case PlaybackMode.repeatAll:
        return 'repeat_all';
      case PlaybackMode.shuffle:
        return 'shuffle';
    }
  }

  static PlaybackMode fromPrefs(String? raw) {
    switch (raw) {
      case 'repeat_one':
        return PlaybackMode.repeatOne;
      case 'repeat_all':
        return PlaybackMode.repeatAll;
      case 'shuffle':
        return PlaybackMode.shuffle;
      case 'off':
      default:
        return PlaybackMode.off;
    }
  }
}

/// Model for current playing audio info
class PlayingAudioInfo {
  final int surahNumber;

  /// 1-based verse number for single ayah playback, 0-based index inside the
  /// current surah segment for playlists. Prefer [verseNumber] when the
  /// actual verse is needed.
  final int? ayahNumber;
  final String reciterId;
  final String? surahName;
  final bool isPlaylist;

  /// Verse number of the first track of the current playlist segment: 0 for a
  /// full surah with its introduction, 1 without it, and the range start for
  /// verse range playback.
  final int firstAyahNumber;

  /// What is heard, whatever the setting says.
  final AudioMode mode;

  const PlayingAudioInfo({
    required this.surahNumber,
    this.ayahNumber,
    required this.reciterId,
    this.surahName,
    this.isPlaylist = false,
    this.firstAyahNumber = 1,
    this.mode = AudioMode.arabicAndWolof,
  });

  /// Whether the Wolof is heard without the recitation in Arabic.
  bool get wolofOnly => mode == AudioMode.wolofOnly;

  /// 1-based verse number currently playing, whatever the playback kind. 0 for
  /// the introduction of a surah.
  int? get verseNumber {
    final raw = ayahNumber;
    if (raw == null) {
      return null;
    }
    return isPlaylist ? raw + firstAyahNumber : raw;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlayingAudioInfo &&
          runtimeType == other.runtimeType &&
          surahNumber == other.surahNumber &&
          ayahNumber == other.ayahNumber &&
          reciterId == other.reciterId &&
          mode == other.mode;

  @override
  int get hashCode => Object.hash(surahNumber, ayahNumber, reciterId, mode);
}

/// Target inside a split ayah playlist for a global surah seek.
class SurahSeekTarget {
  final int ayahIndex;
  final Duration offset;

  const SurahSeekTarget({required this.ayahIndex, required this.offset});
}

class PlaybackCompletedEvent {
  final PlayingAudioInfo audioInfo;
  final PlaybackMode playbackMode;

  const PlaybackCompletedEvent({
    required this.audioInfo,
    required this.playbackMode,
  });
}

/// A queued surah inside the active ConcatenatingAudioSource. Each segment
/// occupies a contiguous range of indices `[startIndex, startIndex + length)`.
/// Multiple segments let the player transition between surahs gaplessly,
/// which is required to keep iOS background audio alive across queue advances.
class _PlaylistSegment {
  final int surahNumber;
  final String reciterId;
  final String? surahName;

  /// Negative when the player starts in the middle of an [ArrivingSurah]: the
  /// first tracks of the surah are then not in it.
  int startIndex;
  final int length;
  final List<String> filePaths;
  final int firstAyahNumber;
  List<Duration?> ayahDurations;

  _PlaylistSegment({
    required this.surahNumber,
    required this.reciterId,
    required this.surahName,
    required this.startIndex,
    required this.length,
    required this.filePaths,
    required this.ayahDurations,
    this.firstAyahNumber = 1,
  });

  int get endIndex => startIndex + length;

  late final AudioMode _mode = audioModeOfSurah(filePaths, reciterId);

  PlayingAudioInfo infoAt(int localIndex) => PlayingAudioInfo(
    surahNumber: surahNumber,
    ayahNumber: localIndex,
    reciterId: reciterId,
    surahName: surahName,
    isPlaylist: true,
    firstAyahNumber: firstAyahNumber,
    mode: _mode,
  );

  bool containsGlobalIndex(int idx) => idx >= startIndex && idx < endIndex;
}

/// One surah's slice of a verse range: contiguous ayah files starting at
/// [firstAyahNumber].
class AyahRangeSegment {
  final int surahNumber;
  final int firstAyahNumber;
  final List<String> filePaths;
  final List<Duration?>? ayahDurations;
  final String? surahName;

  const AyahRangeSegment({
    required this.surahNumber,
    required this.firstAyahNumber,
    required this.filePaths,
    this.ayahDurations,
    this.surahName,
  });
}

class QueuedSurahChange {
  final int? fromSurahNumber;
  final int surahNumber;
  final String reciterId;
  final String? surahName;

  const QueuedSurahChange({
    this.fromSurahNumber,
    required this.surahNumber,
    required this.reciterId,
    required this.surahName,
  });
}

/// Global audio player service using just_audio
class AudioPlayerService {
  static final AudioPlayerService _instance = AudioPlayerService._internal();
  factory AudioPlayerService() => _instance;
  AudioPlayerService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer(useLazyPreparation: false);

  // Streams for reactive state management
  final BehaviorSubject<AudioPlayerState> _playerStateSubject =
      BehaviorSubject<AudioPlayerState>.seeded(AudioPlayerState.idle);
  final BehaviorSubject<PlayingAudioInfo?> _currentAudioSubject =
      BehaviorSubject<PlayingAudioInfo?>.seeded(null);
  final BehaviorSubject<Duration> _positionSubject =
      BehaviorSubject<Duration>.seeded(Duration.zero);
  final BehaviorSubject<Duration?> _durationSubject =
      BehaviorSubject<Duration?>.seeded(null);
  final BehaviorSubject<Duration> _surahGlobalPositionSubject =
      BehaviorSubject<Duration>.seeded(Duration.zero);
  final BehaviorSubject<Duration?> _surahGlobalDurationSubject =
      BehaviorSubject<Duration?>.seeded(null);
  final BehaviorSubject<bool> _surahSeekReadySubject =
      BehaviorSubject<bool>.seeded(false);
  final BehaviorSubject<PlaybackMode> _playbackModeSubject =
      BehaviorSubject<PlaybackMode>.seeded(PlaybackMode.off);
  final PublishSubject<PlaybackCompletedEvent> _playbackCompletedSubject =
      PublishSubject<PlaybackCompletedEvent>();
  final PublishSubject<VerseCompletedEvent> _verseCompletedSubject =
      PublishSubject<VerseCompletedEvent>();

  /// Guards against a second `completed` state for the same track; cleared
  /// by any position discontinuity (seek, loop, auto advance).
  (int, int)? _lastCompletionEmitted;

  // Playlist management. _currentPlaylist / _currentPlaylistIndex /
  // _playlistCachedDurations are LOCAL to the currently-playing segment; they
  // mirror `_segments[_currentSegmentIdx]` so the rest of the service can
  // continue to reason about a single surah at a time.
  List<String> _currentPlaylist = [];
  List<Duration?> _playlistCachedDurations = [];
  int _currentPlaylistIndex = 0;
  bool _isPlayingPlaylist = false;
  bool _isPlayingRange = false;
  final List<_PlaylistSegment> _segments = [];
  int? _currentSegmentIdx;
  final PublishSubject<QueuedSurahChange> _queuedSurahPlayingSubject =
      PublishSubject<QueuedSurahChange>();
  Duration _segmentOffset = Duration.zero;
  bool _isOffsetKnown = true;
  final _playerSubscriptions = <StreamSubscription<dynamic>>[];
  bool _initialized = false;
  int _playbackRevision = 0;

  /// The surah that plays while its verses come, if any. It is always the
  /// first segment of the queue.
  ArrivingSurah? _arriving;
  int _reloadRequests = 0;
  int _loads = 0;
  Timer? _settleLater;
  bool quizAudioActive = false;
  Future<void>? _initializationFuture;

  /// Replaced in tests: [AudioSession] has no public constructor.
  @visibleForTesting
  Future<AudioSession> Function() openAudioSession = () =>
      AudioSession.instance;
  StreamSubscription<AudioInterruptionEvent>? _interruptionSub;
  StreamSubscription<void>? _becomingNoisySub;
  Future<void> Function()? _chapterNextDelegate;
  Future<void> Function()? _chapterPreviousDelegate;
  bool Function()? _canGoChapterNextDelegate;
  bool Function()? _canGoChapterPreviousDelegate;

  static const String _playbackModeKey = 'audio_playback_mode';

  // Getters for streams
  Stream<AudioPlayerState> get playerState => _playerStateSubject.stream;
  Stream<PlayingAudioInfo?> get currentAudio => _currentAudioSubject.stream;
  Stream<Duration> get position => _positionSubject.stream;
  Stream<Duration?> get duration => _durationSubject.stream;
  Stream<Duration> get surahGlobalPosition =>
      _surahGlobalPositionSubject.stream;
  Stream<Duration?> get surahGlobalDuration =>
      _surahGlobalDurationSubject.stream;
  Stream<bool> get surahSeekReady => _surahSeekReadySubject.stream;
  Stream<PlaybackMode> get playbackMode => _playbackModeSubject.stream;
  Stream<PlaybackCompletedEvent> get playbackCompleted =>
      _playbackCompletedSubject.stream;

  /// A verse played to its end: the player moved on by itself to the next
  /// track, or finished the last one. Seeks, skips, pauses and errors emit
  /// nothing. The same verse can come again after a repeat.
  Stream<VerseCompletedEvent> get verseCompleted =>
      _verseCompletedSubject.stream;

  /// Emits when the player crosses into a new surah segment that was
  /// previously queued via [appendSurahToQueue]. Consumers should use this
  /// to update their notion of "currently playing surah" and to top up the
  /// queue with the next surah ahead of time.
  Stream<QueuedSurahChange> get queuedSurahPlaying =>
      _queuedSurahPlayingSubject.stream;

  Stream<PlaybackEvent> get playbackEvents => _audioPlayer.playbackEventStream;

  /// The file that stopped the sound because it is no longer there: a phone
  /// short of room empties the temporary folder by itself.
  Stream<String> get lostFiles => _audioPlayer.errorStream
      .map((_) => _audioPlayer.sequenceState.currentSource)
      .whereType<UriAudioSource>()
      .where((source) => source.uri.isScheme('file'))
      .map((source) => source.uri.toFilePath())
      .where((path) => !File(path).existsSync());

  Stream<PositionDiscontinuity> get seekEvents => _audioPlayer
      .positionDiscontinuityStream
      .where((event) => event.reason == PositionDiscontinuityReason.seek);

  /// While a verse is awaited, what the person last asked for.
  bool get nativePlaying => switch (_arriving) {
    ArrivingSurah(isWaiting: true, :final playWhenReady) => playWhenReady,
    _ => _audioPlayer.playing,
  };

  /// Whether the next verse of the surah is not on the phone yet.
  bool get isWaitingForVerse => _arriving?.isWaiting ?? false;

  /// Whether the surah of this ticket, see [playArrivingSurah], is still the
  /// one being played.
  bool isArriving(int ticket) => _arriving?.ticket == ticket;

  /// Whether the player has the surah up to its end, so that another one may
  /// follow it.
  bool get holdsSurahEnd => _arriving?.reachesEnd ?? true;
  int get playbackRevision => _playbackRevision;
  ProcessingState get processingState => isWaitingForVerse
      ? ProcessingState.buffering
      : _audioPlayer.processingState;
  double get speed => _audioPlayer.speed;
  Duration get notificationPosition => _isPlayingPlaylist
      ? computeGlobalPosition(
          segmentDurations: _playlistCachedDurations,
          currentIndex: _localIndexForCurrentPosition(),
          currentPosition: _arriving?.wanted == null
              ? _audioPlayer.position
              : _arriving!.offset,
        )
      : _audioPlayer.position;

  // Current values

  AudioPlayerState get currentPlayerState => _playerStateSubject.value;
  PlayingAudioInfo? get currentPlayingAudio => _currentAudioSubject.value;
  bool get isPlaying => currentPlayerState == AudioPlayerState.playing;
  bool get isPlayingPlaylist => _isPlayingPlaylist;

  /// Whether files of this surah are loaded, playing or not, the surahs
  /// queued before and after the current one included.
  /// Without [reciterId], whoever recites it.
  bool holdsSurah(String? reciterId, int surahNumber) {
    bool isIt(String id, int surah) =>
        surah == surahNumber && (reciterId == null || id == reciterId);
    final current = currentPlayingAudio;
    return current != null && isIt(current.reciterId, current.surahNumber) ||
        _segments.any(
          (segment) => isIt(segment.reciterId, segment.surahNumber),
        );
  }

  /// Whether the active playlist is a user-selected verse range (see
  /// [playAyahRange]) rather than a full surah.
  bool get isPlayingRange => _isPlayingRange;
  int get currentPlaylistIndex => _currentPlaylistIndex;
  int get currentPlaylistLength => _currentPlaylist.length;
  bool get canSkipToNext =>
      _isPlayingPlaylist && _currentPlaylistIndex < _currentPlaylist.length - 1;
  bool get canSkipToPrevious => _isPlayingPlaylist && _currentPlaylistIndex > 0;
  bool get canGoToNextChapter => _canGoChapterNextDelegate?.call() ?? false;
  bool get canGoToPreviousChapter =>
      _canGoChapterPreviousDelegate?.call() ?? false;
  Duration get currentPosition => _positionSubject.value;
  Duration? get currentDuration => _durationSubject.value;
  Duration get currentSurahGlobalPosition => _surahGlobalPositionSubject.value;
  Duration? get currentSurahGlobalDuration => _surahGlobalDurationSubject.value;
  bool get isSurahSeekReady => _surahSeekReadySubject.value;
  PlaybackMode get currentPlaybackMode => _playbackModeSubject.value;

  /// Initialize the audio player service
  Future<void> initialize() {
    _initializationFuture ??= _initializeInternal();
    return _initializationFuture!;
  }

  Future<void> _initializeInternal() async {
    if (_initialized) {
      return;
    }
    _initialized = true;
    await reloadPlaybackModeFromPrefs();
    await _configureAudioSession();

    // Listen to player state changes
    _playerSubscriptions.add(
      _audioPlayer.playerStateStream.listen(_handlePlayerState),
    );

    // Listen to position changes
    _playerSubscriptions.add(
      _audioPlayer.positionStream.listen((position) {
        // The player still stands on the former verse.
        if (isWaitingForVerse) return;
        _positionSubject.add(position);
        _emitPosition(position);
      }),
    );

    // Listen to duration changes
    _playerSubscriptions.add(
      _audioPlayer.durationStream.listen((duration) {
        _durationSubject.add(duration);
        _emitSurahTimeline();
      }),
    );

    _playerSubscriptions.add(
      _audioPlayer.currentIndexStream.listen((globalIndex) {
        if (!_isPlayingPlaylist || globalIndex == null || isWaitingForVerse) {
          return;
        }
        _handleGlobalIndexChange(globalIndex);
        unawaited(_settleArriving());
      }),
    );

    _playerSubscriptions.add(
      _audioPlayer.sequenceStateStream.listen((_) {
        _emitSurahTimeline();
      }),
    );

    _playerSubscriptions.add(
      _audioPlayer.positionDiscontinuityStream.listen((discontinuity) {
        _lastCompletionEmitted = null;
        if (_loads > 0 ||
            discontinuity.reason != PositionDiscontinuityReason.autoAdvance) {
          return;
        }
        final finished = discontinuity.previousEvent.currentIndex;
        // Already told when it ended: the next verse has just been added.
        if (finished == null || finished == _arriving?.endedAt) return;
        _emitVerseCompleted(finished);
      }),
    );
  }

  /// Gives other files to the player. It then reports that the track changed
  /// by itself, as at the end of a verse, though none was heard to its end.
  Future<void> _load(Future<void> Function() change) async {
    _loads++;
    try {
      await change();
    } finally {
      _loads--;
    }
  }

  void _handlePlayerState(PlayerState playerState) {
    if (isWaitingForVerse) {
      _publishWaiting();
      return;
    }
    switch (playerState.processingState) {
      case ProcessingState.idle:
        _playerStateSubject.add(AudioPlayerState.idle);
      case ProcessingState.loading:
      case ProcessingState.buffering:
        _playerStateSubject.add(AudioPlayerState.loading);
      case ProcessingState.ready:
        _playerStateSubject.add(
          _audioPlayer.playing
              ? AudioPlayerState.playing
              : AudioPlayerState.paused,
        );
      case ProcessingState.completed:
        final track = _audioPlayer.currentIndex ?? 0;
        // An end told late: other verses were added behind it since.
        if (_arriving case final arriving?
            when _currentSegmentIdx == 0 &&
                arriving.windowStart + track < arriving.windowEnd - 1) {
          return;
        }
        // Published before the completion handler resets the session.
        _emitVerseCompleted(track);
        if (_waitAfter(track)) return;
        _handlePlaybackCompleted();
    }
  }

  List<PlaylistSpan> get _playlistSpans => [
    for (final segment in _segments)
      PlaylistSpan(
        surah: segment.surahNumber,
        reciterId: segment.reciterId,
        startIndex: segment.startIndex,
        length: segment.length,
        firstAyah: segment.firstAyahNumber,
        filePaths: segment.filePaths,
      ),
  ];

  void _emitVerseCompleted(int globalIndex) {
    final key = (_playbackRevision, globalIndex);
    if (_lastCompletionEmitted == key) return;
    final current = _currentAudioSubject.value;
    ({int surah, int ayah, String reciterId})? verse;
    var mode = AudioMode.arabicAndWolof;
    if (_isPlayingPlaylist && _segments.isNotEmpty) {
      verse = verseAtGlobalIndex(_playlistSpans, globalIndex);
      for (final segment in _segments) {
        if (segment.containsGlobalIndex(globalIndex)) {
          mode = segment.infoAt(0).mode;
        }
      }
    } else if (current != null && !current.isPlaylist) {
      mode = current.mode;
      final ayah = current.ayahNumber;
      if (ayah != null) {
        verse = (
          surah: current.surahNumber,
          ayah: ayah,
          reciterId: current.reciterId,
        );
      }
    }
    if (verse == null || _verseCompletedSubject.isClosed) return;
    _lastCompletionEmitted = key;
    _verseCompletedSubject.add(
      VerseCompletedEvent(
        surah: verse.surah,
        ayah: verse.ayah,
        reciterId: verse.reciterId,
        mode: mode,
        playbackRevision: _playbackRevision,
      ),
    );
  }

  /// Plays the loaded tafsir queue from [ayah] of [surah]. False when that
  /// verse is not in the queue (another surah was loaded since), so the
  /// caller can load the surah again.
  Future<bool> playFromAyah({required int surah, required int ayah}) async {
    if (!_isPlayingPlaylist || quizAudioActive) return false;
    for (final segment in _segments) {
      if (segment.surahNumber != surah) continue;
      var local = segment.filePaths.indexWhere(
        (path) => ayahOfTafsirFile(path) == ayah,
      );
      if (local < 0 &&
          segment.filePaths.every((path) => ayahOfTafsirFile(path) == null)) {
        local = ayah - segment.firstAyahNumber;
      }
      if (local < 0 || local >= segment.length) continue;
      if (_arriving != null && identical(segment, _segments.first)) {
        _currentSegmentIdx = 0;
        await _goToLocal(local);
        unawaited(resume());
        return true;
      }
      await _audioPlayer.seek(Duration.zero, index: segment.startIndex + local);
      // `play()` completes when playback stops; do not wait for it.
      unawaited(_audioPlayer.play());
      return true;
    }
    return false;
  }

  /// Play a single ayah
  Future<void> playAyah({
    required String filePath,
    required int surahNumber,
    required int ayahNumber,
    required String reciterId,
    String? surahName,
  }) async {
    try {
      await _replaceCurrentPlayback();

      _currentAudioSubject.add(
        PlayingAudioInfo(
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
          reciterId: reciterId,
          surahName: surahName,
          isPlaylist: false,
          mode: audioModeOf(filePath, reciterId),
        ),
      );

      await _load(() => _audioPlayer.setFilePath(filePath));
      await _audioPlayer.play();
      _emitSurahTimeline();
    } catch (e) {
      _playerStateSubject.add(AudioPlayerState.error);
      rethrow;
    }
  }

  /// Play an entire surah as a playlist
  Future<void> playSurahPlaylist({
    required List<String> filePaths,
    required int surahNumber,
    required String reciterId,
    String? surahName,
    List<Duration?>? ayahDurations,
    int startIndex = 0,
  }) async {
    try {
      await _replaceCurrentPlayback();
      if (filePaths.isEmpty) {
        return;
      }

      final normalizedDurations = _normalizeDurations(
        rawDurations: ayahDurations,
        expectedLength: filePaths.length,
      );

      _segments
        ..clear()
        ..add(
          _PlaylistSegment(
            surahNumber: surahNumber,
            reciterId: reciterId,
            surahName: surahName,
            startIndex: 0,
            length: filePaths.length,
            filePaths: List<String>.from(filePaths),
            ayahDurations: List<Duration?>.from(normalizedDurations),
            firstAyahNumber: _firstAyahOf(filePaths),
          ),
        );
      _currentSegmentIdx = 0;

      _currentPlaylist = List<String>.from(filePaths);
      _currentPlaylistIndex = startIndex.clamp(0, filePaths.length - 1);
      _isPlayingPlaylist = true;
      _playlistCachedDurations = List<Duration?>.from(normalizedDurations);

      _currentAudioSubject.add(_segments.single.infoAt(_currentPlaylistIndex));

      await _load(
        () => _audioPlayer.setAudioSources(
          filePaths.map((path) => AudioSource.file(path)).toList(),
          initialIndex: _currentPlaylistIndex,
          initialPosition: Duration.zero,
        ),
      );
      _emitSurahTimeline();
      await _audioPlayer.play();
    } catch (e) {
      _playerStateSubject.add(AudioPlayerState.error);
      rethrow;
    }
  }

  /// Play a contiguous verse range, possibly spanning several surahs. Each
  /// [AyahRangeSegment] becomes one playlist segment so the player moves from
  /// one surah to the next gaplessly. The range stops at its last verse, or
  /// loops back to its first verse in repeat modes.
  Future<void> playAyahRange({
    required List<AyahRangeSegment> segments,
    required String reciterId,
  }) async {
    try {
      await _replaceCurrentPlayback();
      final playable = segments
          .where((segment) => segment.filePaths.isNotEmpty)
          .toList();
      if (playable.isEmpty) {
        return;
      }

      var nextStartIndex = 0;
      for (final segment in playable) {
        _segments.add(
          _PlaylistSegment(
            surahNumber: segment.surahNumber,
            reciterId: reciterId,
            surahName: segment.surahName,
            startIndex: nextStartIndex,
            length: segment.filePaths.length,
            filePaths: List<String>.from(segment.filePaths),
            ayahDurations: _normalizeDurations(
              rawDurations: segment.ayahDurations,
              expectedLength: segment.filePaths.length,
            ),
            firstAyahNumber: segment.firstAyahNumber,
          ),
        );
        nextStartIndex += segment.filePaths.length;
      }

      final first = _segments.first;
      _currentSegmentIdx = 0;
      _currentPlaylist = List<String>.from(first.filePaths);
      _currentPlaylistIndex = 0;
      _playlistCachedDurations = List<Duration?>.from(first.ayahDurations);
      _isPlayingPlaylist = true;
      _isPlayingRange = true;

      _currentAudioSubject.add(first.infoAt(0));

      await _load(
        () => _audioPlayer.setAudioSources(
          [
            for (final segment in _segments)
              ...segment.filePaths.map((path) => AudioSource.file(path)),
          ],
          initialIndex: 0,
          initialPosition: Duration.zero,
        ),
      );
      _emitSurahTimeline();
      await _audioPlayer.play();
    } catch (e) {
      _playerStateSubject.add(AudioPlayerState.error);
      rethrow;
    }
  }

  /// Plays a surah whose verses are still coming, from [startAyah] on.
  /// [verses] are all those it will have, with the files they will be in;
  /// [ready] are the ones already there, and [verseArrived] tells the others.
  ///
  /// [onNeeded] is given the verse the player waits for. With [isRange], they
  /// are a passage and not the whole surah. Returns the ticket that
  /// [verseArrived] asks for.
  Future<int> playArrivingSurah({
    required List<AyahAudio> verses,
    required Iterable<int> ready,
    required int startAyah,
    required void Function(int ayah) onNeeded,
    String? surahName,
    bool isRange = false,
  }) async {
    assert(verses.isNotEmpty);
    final replaced = _replaceCurrentPlayback();
    final ticket = _playbackRevision;
    await replaced;
    // Another playback was asked for in the meantime.
    if (ticket != _playbackRevision) return ticket;

    final AyahAudio(:surahNumber, :reciterId) = verses.first;
    final paths = [for (final verse in verses) verse.localPath];
    final durations = _normalizeDurations(
      rawDurations: [for (final verse in verses) verse.duration],
      expectedLength: verses.length,
    );
    _segments.add(
      _PlaylistSegment(
        surahNumber: surahNumber,
        reciterId: reciterId,
        surahName: surahName,
        startIndex: 0,
        length: paths.length,
        filePaths: paths,
        ayahDurations: durations,
        firstAyahNumber: verses.first.ayahNumber,
      ),
    );
    _currentSegmentIdx = 0;
    _currentPlaylist = List<String>.from(paths);
    _playlistCachedDurations = List<Duration?>.from(durations);
    _isPlayingPlaylist = true;
    _isPlayingRange = isRange;

    final ayahs = [for (final verse in verses) verse.ayahNumber];
    final start = ayahs.indexOf(startAyah);
    _arriving = ArrivingSurah(
      ticket: ticket,
      ayahs: ayahs,
      ready: ready,
      start: start < 0 ? 0 : start,
      onNeeded: onNeeded,
    );
    _awaitTrack(_arriving!);
    return ticket;
  }

  /// A verse of [playArrivingSurah] is whole on the phone. Nothing happens
  /// when another playback has started since, or when it was already there.
  void verseArrived(int ticket, int ayah, {String? path, Duration? duration}) {
    final arriving = _arriving;
    if (arriving == null || arriving.ticket != ticket) return;
    final track = arriving.markReady(ayah);
    if (track == null) return;
    final segment = _segments.first;
    if (path != null) segment.filePaths[track] = path;
    if (duration != null && duration > Duration.zero) {
      segment.ayahDurations[track] = duration;
    }
    if (_currentSegmentIdx == 0) {
      _currentPlaylist[track] = segment.filePaths[track];
      _playlistCachedDurations[track] ??= segment.ayahDurations[track];
      _emitSurahTimeline();
    }
    unawaited(_settleArriving());
  }

  /// The player reached the last verse it holds: true when others are still
  /// to come, so that the surah is not over.
  bool _waitAfter(int track) {
    final arriving = _arriving;
    if (arriving == null || arriving.reachesEnd || _currentSegmentIdx != 0) {
      return false;
    }
    arriving
      ..endedAt = track
      ..playWhenReady = _audioPlayer.playing
      ..goTo(arriving.windowEnd);
    _awaitTrack(arriving);
    return true;
  }

  /// Shows the awaited verse as the current one, and asks for it.
  void _awaitTrack(ArrivingSurah arriving) {
    final track = arriving.wanted!;
    _currentSegmentIdx = 0;
    _currentPlaylistIndex = track;
    _currentAudioSubject.add(_segments.first.infoAt(track));
    _positionSubject.add(arriving.offset);
    _emitSurahTimeline();
    _publishWaiting();
    if (!arriving.isReady(track)) arriving.onNeeded(arriving.ayahs[track]);
    unawaited(_settleArriving());
  }

  void _publishWaiting() => _playerStateSubject.add(
    _arriving!.playWhenReady
        ? AudioPlayerState.loading
        : AudioPlayerState.paused,
  );

  /// Moves to a track of the current surah, on the phone or not.
  Future<void> _goToLocal(int local, [Duration offset = Duration.zero]) async {
    final arriving = _arriving;
    if (arriving == null || _currentSegmentIdx != 0) {
      await _audioPlayer.seek(offset, index: _globalIndexForLocal(local));
      return;
    }
    arriving.endedAt = null;
    if (!arriving.isWaiting) {
      if (arriving.holds(local)) {
        await _audioPlayer.seek(offset, index: _globalIndexForLocal(local));
        return;
      }
      arriving.playWhenReady = _audioPlayer.playing;
    }
    arriving.goTo(local, offset);
    _awaitTrack(arriving);
  }

  /// Gives the player the verses that are there, one change at a time. The
  /// last thing asked for wins: everything is looked at again after each wait.
  Future<void> _settleArriving() async {
    final arriving = _arriving;
    if (arriving == null || arriving.isSettling) return;
    arriving.isSettling = true;
    bool isCurrent() => identical(arriving, _arriving);
    try {
      while (isCurrent()) {
        final track = arriving.wanted;
        final moves = arriving.moves;
        if (track != null && arriving.holds(track)) {
          await _audioPlayer.seek(
            arriving.offset,
            index: _globalIndexForLocal(track),
          );
          if (isCurrent() && moves == arriving.moves) _resume(arriving);
        } else if (arriving.shouldAppend(_currentPlaylistIndex) &&
            (track == null || track == arriving.windowEnd) &&
            arriving.windowStart < arriving.windowEnd &&
            _segments.length == 1) {
          if (track == null && !_canAddFiles) {
            _settleLater ??= Timer(_addRetry, () {
              _settleLater = null;
              unawaited(_settleArriving());
            });
            return;
          }
          final end = arriving.runFrom(arriving.windowEnd);
          await _audioPlayer.addAudioSources(
            _sourcesOf(_segments.first, arriving.windowEnd, end),
          );
          arriving.windowEnd = end;
        } else if (track != null && arriving.isReady(track)) {
          final end = arriving.runFrom(track);
          // The surahs queued behind go away with the former tracks.
          _segments.removeRange(1, _segments.length);
          _segments.first.startIndex = -track;
          arriving
            ..windowStart = track
            ..windowEnd = end
            ..endedAt = null;
          await _load(
            () => _audioPlayer.setAudioSources(
              _sourcesOf(_segments.first, track, end),
              initialIndex: 0,
              initialPosition: arriving.offset,
            ),
          );
          if (isCurrent() && moves == arriving.moves) _resume(arriving);
        } else {
          // Nothing of the former verse is heard meanwhile. One that ended by
          // itself is silent already, and the app stays alive a bit longer.
          if (track == null ||
              arriving.endedAt != null ||
              !_audioPlayer.playing) {
            return;
          }
          await _audioPlayer.pause();
        }
      }
    } catch (_) {
      // A load replaced by the one of another playback is no error.
      if (isCurrent()) _playerStateSubject.add(AudioPlayerState.error);
    } finally {
      arriving.isSettling = false;
    }
  }

  static const _addRetry = Duration(milliseconds: 100);
  static const _verseStart = Duration(milliseconds: 400);
  static const _verseEnd = Duration(milliseconds: 300);

  /// Whether files can be added without being heard. An iPhone announces the
  /// next track slightly before it is on it: files added in between send it
  /// back to the former verse, which is heard and counted again.
  bool get _canAddFiles {
    if (!_audioPlayer.playing ||
        _audioPlayer.processingState == ProcessingState.completed) {
      return true;
    }
    final position = _audioPlayer.position;
    final duration = _audioPlayer.duration;
    return position >= _verseStart &&
        (duration == null || position <= duration - _verseEnd);
  }

  List<AudioSource> _sourcesOf(_PlaylistSegment segment, int from, int to) => [
    for (final path in segment.filePaths.sublist(from, to))
      AudioSource.file(path),
  ];

  /// The awaited verse is in the player.
  void _resume(ArrivingSurah arriving) {
    arriving.arrived();
    if (arriving.playWhenReady) {
      // `play()` completes when playback stops; do not wait for it.
      if (!_audioPlayer.playing) unawaited(_audioPlayer.play());
      _playerStateSubject.add(AudioPlayerState.playing);
    } else {
      _playerStateSubject.add(AudioPlayerState.paused);
    }
    _emitSurahTimeline();
  }

  /// Append the next surah's ayahs to the currently playing ConcatenatingAudioSource.
  ///
  /// The player transitions across surah boundaries without ever stopping its
  /// audio output. This is what keeps iOS background audio alive during
  /// `repeat all` / `shuffle` queue advances — iOS only keeps a backgrounded
  /// app running while audio is actively being produced.
  ///
  /// Returns `true` if the surah was queued, `false` otherwise (e.g. nothing
  /// is currently playing, or the source isn't a ConcatenatingAudioSource).
  Future<bool> appendSurahToQueue({
    required List<String> filePaths,
    required int surahNumber,
    required String reciterId,
    String? surahName,
    List<Duration?>? ayahDurations,
  }) async {
    if (filePaths.isEmpty || !_canQueue(reciterId, surahNumber)) return false;
    final revision = _playbackRevision;
    // A verse of less than a second has no such moment: a few are waited for.
    for (var i = 0; i < 50 && !_canAddFiles; i++) {
      await Future<void>.delayed(_addRetry);
    }
    if (revision != _playbackRevision || !_canQueue(reciterId, surahNumber)) {
      return false;
    }

    final startIndex = _segments.last.endIndex;
    final normalizedDurations = _normalizeDurations(
      rawDurations: ayahDurations,
      expectedLength: filePaths.length,
    );

    try {
      await _audioPlayer.addAudioSources(
        filePaths.map((path) => AudioSource.file(path)).toList(),
      );
    } catch (_) {
      return false;
    }

    _segments.add(
      _PlaylistSegment(
        surahNumber: surahNumber,
        reciterId: reciterId,
        surahName: surahName,
        startIndex: startIndex,
        length: filePaths.length,
        filePaths: List<String>.from(filePaths),
        ayahDurations: List<Duration?>.from(normalizedDurations),
        firstAyahNumber: _firstAyahOf(filePaths),
      ),
    );
    return true;
  }

  bool _canQueue(String reciterId, int surahNumber) {
    if (!_isPlayingPlaylist ||
        _isPlayingRange ||
        _segments.isEmpty ||
        // Its last verses come first.
        !(_arriving?.reachesEnd ?? true) ||
        isWaitingForVerse) {
      return false;
    }
    // Skip if the surah is already queued ahead of the currently-playing one
    // (avoids unbounded growth when the cubit re-triggers a top-up).
    return !_segments
        .skip((_currentSegmentIdx ?? 0) + 1)
        .any(
          (segment) =>
              segment.surahNumber == surahNumber &&
              segment.reciterId == reciterId,
        );
  }

  /// A full surah starts with its introduction, `SSS-000.mp3`, when it has
  /// one: without this, every verse would be counted one too far.
  static int _firstAyahOf(List<String> filePaths) =>
      ayahOfTafsirFile(filePaths.first) ?? 1;

  /// Plays the same verses from the files that [audiosOf] gives now, after a
  /// choice that changes them (Wolof only, for one). The current verse starts
  /// again, or stays paused.
  Future<void> reloadFiles(
    Future<List<AyahAudio>> Function(String reciterId, int surahNumber)
    audiosOf,
  ) async {
    final request = ++_reloadRequests;
    final revision = _playbackRevision;
    // Another choice, another playback, or the end came in the meantime.
    bool isOutdated() =>
        request != _reloadRequests ||
        revision != _playbackRevision ||
        currentPlayingAudio == null;

    if (isOutdated()) return;
    // Its other files are not there either: whoever gives them starts again.
    if (!(_arriving?.isComplete ?? true)) return;
    if (!_isPlayingPlaylist) {
      final verse = currentPlayingAudio!;
      final audios = await audiosOf(verse.reciterId, verse.surahNumber);
      final index = audios.indexWhere(
        (audio) => audio.ayahNumber == verse.ayahNumber,
      );
      if (isOutdated() || index < 0) return;
      _playbackRevision++;
      _currentAudioSubject.add(
        PlayingAudioInfo(
          surahNumber: verse.surahNumber,
          ayahNumber: verse.ayahNumber,
          reciterId: verse.reciterId,
          surahName: verse.surahName,
          mode: audioModeOf(audios[index].localPath, verse.reciterId),
        ),
      );
      await _load(() => _audioPlayer.setFilePath(audios[index].localPath));
      _emitSurahTimeline();
      return;
    }

    // A range loops on all its surahs; what a queue played is behind it.
    final firstKept = _isPlayingRange ? 0 : _currentSegmentIdx ?? 0;
    final segments = <_PlaylistSegment>[];
    for (final old in _segments.sublist(firstKept)) {
      var audios = await audiosOf(old.reciterId, old.surahNumber);
      if (isOutdated()) return;
      if (_isPlayingRange) {
        audios = [
          for (final audio in audios)
            if (audio.ayahNumber >= old.firstAyahNumber &&
                audio.ayahNumber < old.firstAyahNumber + old.length)
              audio,
        ];
      }
      final paths = audios.isEmpty
          ? old.filePaths
          : [for (final audio in audios) audio.localPath];
      segments.add(
        _PlaylistSegment(
          surahNumber: old.surahNumber,
          reciterId: old.reciterId,
          surahName: old.surahName,
          startIndex: segments.isEmpty ? 0 : segments.last.endIndex,
          length: paths.length,
          filePaths: paths,
          ayahDurations: audios.isEmpty
              ? old.ayahDurations
              : [for (final audio in audios) audio.duration],
          firstAyahNumber: audios.isEmpty
              ? old.firstAyahNumber
              : audios.first.ayahNumber,
        ),
      );
    }

    // The player went on while the files were being read.
    final index = (_currentSegmentIdx ?? 0) - firstKept;
    if (index >= segments.length) return;
    final current = segments[index];
    final heard = _segments[firstKept + index].infoAt(_currentPlaylistIndex);
    // The introduction has no Wolof file: the surah then begins at verse 1.
    final local = (heard.verseNumber! - current.firstAyahNumber).clamp(
      0,
      current.length - 1,
    );

    _playbackRevision++;
    _arriving = null;
    _segments
      ..clear()
      ..addAll(segments);
    _currentSegmentIdx = index;
    _currentPlaylist = List<String>.from(current.filePaths);
    _playlistCachedDurations = List<Duration?>.from(current.ayahDurations);
    _currentPlaylistIndex = local;
    _currentAudioSubject.add(current.infoAt(local));
    // A player that is playing goes on by itself with its new files.
    await _load(
      () => _audioPlayer.setAudioSources(
        [
          for (final segment in segments)
            ...segment.filePaths.map((path) => AudioSource.file(path)),
        ],
        initialIndex: current.startIndex + local,
        initialPosition: Duration.zero,
      ),
    );
    _emitSurahTimeline();
  }

  bool get hasQueuedSurahAhead {
    final currentIdx = _currentSegmentIdx;
    if (currentIdx == null) return false;
    return currentIdx + 1 < _segments.length;
  }

  /// The surah currently expected to play after the active one, if any was
  /// pre-queued via [appendSurahToQueue].
  QueuedSurahChange? get nextQueuedSurah {
    final currentIdx = _currentSegmentIdx;
    if (currentIdx == null) return null;
    if (currentIdx + 1 >= _segments.length) return null;
    final current = _segments[currentIdx];
    final next = _segments[currentIdx + 1];
    return QueuedSurahChange(
      fromSurahNumber: current.surahNumber,
      surahNumber: next.surahNumber,
      reciterId: next.reciterId,
      surahName: next.surahName,
    );
  }

  void _handleGlobalIndexChange(int globalIndex) {
    if (_segments.isEmpty) {
      _currentPlaylistIndex = globalIndex;
      _syncCurrentAudioAyahIndex(globalIndex);
      _emitSurahTimeline();
      return;
    }

    final segmentIdx = _findSegmentForGlobalIndex(globalIndex);
    if (segmentIdx == null) {
      return;
    }

    final segment = _segments[segmentIdx];
    final localIndex = globalIndex - segment.startIndex;

    if (segmentIdx != _currentSegmentIdx) {
      final previousSegmentIdx = _currentSegmentIdx;
      final previousSegment =
          previousSegmentIdx != null &&
              previousSegmentIdx >= 0 &&
              previousSegmentIdx < _segments.length
          ? _segments[previousSegmentIdx]
          : null;

      // The player crossed into a new surah without us stopping it — this is
      // the gapless transition path. Swap our "current segment" state to the
      // new surah and emit fresh now-playing info.
      _currentSegmentIdx = segmentIdx;
      _currentPlaylist = List<String>.from(segment.filePaths);
      _playlistCachedDurations = List<Duration?>.from(segment.ayahDurations);
      _currentPlaylistIndex = localIndex;

      _currentAudioSubject.add(segment.infoAt(localIndex));
      _queuedSurahPlayingSubject.add(
        QueuedSurahChange(
          fromSurahNumber: previousSegment?.surahNumber,
          surahNumber: segment.surahNumber,
          reciterId: segment.reciterId,
          surahName: segment.surahName,
        ),
      );
    } else {
      _currentPlaylistIndex = localIndex;
      _syncCurrentAudioAyahIndex(localIndex);
    }

    _emitSurahTimeline();
  }

  int? _findSegmentForGlobalIndex(int globalIndex) {
    for (var i = 0; i < _segments.length; i++) {
      if (_segments[i].containsGlobalIndex(globalIndex)) {
        return i;
      }
    }
    return null;
  }

  int _globalIndexForLocal(int localIndex) {
    final segmentIdx = _currentSegmentIdx;
    if (segmentIdx == null) {
      return localIndex;
    }
    return _segments[segmentIdx].startIndex + localIndex;
  }

  /// Live update of known ayah durations for current surah playlist.
  void updatePlaylistDurations({
    required String reciterId,
    required int surahNumber,
    required List<Duration?> durations,
  }) {
    if (!_isPlayingPlaylist || _currentPlaylist.isEmpty) {
      return;
    }
    final current = _currentAudioSubject.value;
    if (current == null ||
        !current.isPlaylist ||
        current.reciterId != reciterId ||
        current.surahNumber != surahNumber) {
      return;
    }
    _playlistCachedDurations = _normalizeDurations(
      rawDurations: durations,
      expectedLength: _currentPlaylist.length,
    );
    final segmentIdx = _currentSegmentIdx;
    if (segmentIdx != null && segmentIdx < _segments.length) {
      _segments[segmentIdx].ayahDurations = List<Duration?>.from(
        _playlistCachedDurations,
      );
    }
    _emitSurahTimeline();
  }

  /// Pause playback
  Future<void> pause() async {
    if (_arriving case final arriving? when arriving.isWaiting) {
      arriving.playWhenReady = false;
      _publishWaiting();
    }
    await _audioPlayer.pause();
  }

  /// Resume playback
  Future<void> resume() async {
    if (quizAudioActive) return;
    if (_arriving case final arriving? when arriving.isWaiting) {
      arriving.playWhenReady = true;
      _publishWaiting();
      return;
    }
    await _audioPlayer.play();
  }

  /// Stop playback
  Future<void> stop() async {
    await _stop();
  }

  void configureChapterNavigation({
    required Future<void> Function() onNextChapter,
    required Future<void> Function() onPreviousChapter,
    required bool Function() canGoNextChapter,
    required bool Function() canGoPreviousChapter,
  }) {
    _chapterNextDelegate = onNextChapter;
    _chapterPreviousDelegate = onPreviousChapter;
    _canGoChapterNextDelegate = canGoNextChapter;
    _canGoChapterPreviousDelegate = canGoPreviousChapter;
  }

  void clearChapterNavigation() {
    _chapterNextDelegate = null;
    _chapterPreviousDelegate = null;
    _canGoChapterNextDelegate = null;
    _canGoChapterPreviousDelegate = null;
  }

  Future<void> skipToNextChapter() async {
    final action = _chapterNextDelegate;
    if (action == null) {
      return;
    }
    await action();
  }

  Future<void> skipToPreviousChapter() async {
    final action = _chapterPreviousDelegate;
    if (action == null) {
      return;
    }
    await action();
  }

  /// Seek to a specific position
  Future<void> seek(Duration position) async {
    if (_isPlayingPlaylist) {
      await seekWithinSurah(position);
      return;
    }
    await _audioPlayer.seek(position);
  }

  /// Seek on the global surah timeline, independent of ayah split.
  Future<void> seekWithinSurah(Duration target) async {
    if (!_isPlayingPlaylist) {
      await _audioPlayer.seek(target);
      return;
    }

    final segmentDurations = _playlistDurations();
    if (segmentDurations == null || segmentDurations.isEmpty) {
      return;
    }

    final seekTarget = mapGlobalSeekTarget(
      target: target,
      segmentDurations: segmentDurations,
    );
    _currentPlaylistIndex = seekTarget.ayahIndex;
    _syncCurrentAudioAyahIndex(seekTarget.ayahIndex);
    await _goToLocal(seekTarget.ayahIndex, seekTarget.offset);
    _emitSurahTimeline();
  }

  /// Seek relative to current position.
  Future<void> seekBy(Duration delta) async {
    if (_isPlayingPlaylist) {
      final target = computeSeekTarget(
        current: _surahGlobalPositionSubject.value,
        delta: delta,
        total: _surahGlobalDurationSubject.value,
      );
      await seekWithinSurah(target);
      return;
    }

    final target = computeSeekTarget(
      current: _positionSubject.value,
      delta: delta,
      total: _durationSubject.value,
    );

    await _audioPlayer.seek(target);
  }

  /// Skip to next track in playlist
  Future<void> skipToNext() async {
    if (_isPlayingPlaylist &&
        _currentPlaylistIndex < _currentPlaylist.length - 1) {
      final nextIndex = _currentPlaylistIndex + 1;
      _currentPlaylistIndex = nextIndex;
      _syncCurrentAudioAyahIndex(nextIndex);
      await _goToLocal(nextIndex);
      _emitSurahTimeline();
    }
  }

  /// Skip to previous track in playlist
  Future<void> skipToPrevious() async {
    if (_isPlayingPlaylist && _currentPlaylistIndex > 0) {
      final previousIndex = _currentPlaylistIndex - 1;
      _currentPlaylistIndex = previousIndex;
      _syncCurrentAudioAyahIndex(previousIndex);
      await _goToLocal(previousIndex);
      _emitSurahTimeline();
    }
  }

  /// Set volume (0.0 to 1.0)
  Future<void> setVolume(double volume) async {
    await _audioPlayer.setVolume(volume.clamp(0.0, 1.0));
  }

  PlaybackMode nextPlaybackMode(PlaybackMode current) {
    switch (current) {
      case PlaybackMode.off:
        return PlaybackMode.repeatOne;
      case PlaybackMode.repeatOne:
        return PlaybackMode.repeatAll;
      case PlaybackMode.repeatAll:
        return PlaybackMode.shuffle;
      case PlaybackMode.shuffle:
        return PlaybackMode.off;
    }
  }

  Future<void> cyclePlaybackMode() async {
    await setPlaybackMode(nextPlaybackMode(currentPlaybackMode));
  }

  Future<void> setPlaybackMode(PlaybackMode mode) async {
    _playbackModeSubject.add(mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_playbackModeKey, mode.prefsValue);
    } catch (_) {
      // Keep the in-memory mode even if persistence fails.
    }
  }

  Future<void> reloadPlaybackModeFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_playbackModeKey);
      _playbackModeSubject.add(PlaybackModeX.fromPrefs(stored));
    } catch (_) {
      _playbackModeSubject.add(PlaybackMode.off);
    }
  }

  /// Describes the audio of the app without taking it: this runs when the app
  /// opens, and activating the session would stop the music of another app.
  /// just_audio activates it at each `play()`.
  Future<void> _configureAudioSession() async {
    try {
      final session = await openAudioSession();
      await session.configure(const AudioSessionConfiguration.music());
      await _interruptionSub?.cancel();
      _interruptionSub = session.interruptionEventStream.listen((event) async {
        if (event.begin) {
          if (event.type == AudioInterruptionType.duck) {
            await _audioPlayer.setVolume(0.5);
            return;
          }
          await pause();
          return;
        }
        if (event.type == AudioInterruptionType.duck) {
          await _audioPlayer.setVolume(1.0);
        }
      });
      await _becomingNoisySub?.cancel();
      _becomingNoisySub = session.becomingNoisyEventStream.listen((_) async {
        await pause();
      });
    } catch (_) {
      // Audio playback still works without explicit session configuration,
      // but iOS background behavior is more reliable when this succeeds.
    }
  }

  /// Dispose resources
  Future<void> dispose() async {
    _settleLater?.cancel();
    await _interruptionSub?.cancel();
    await _becomingNoisySub?.cancel();
    for (final subscription in _playerSubscriptions) {
      await subscription.cancel();
    }
    await _audioPlayer.dispose();
    await _playerStateSubject.close();
    await _currentAudioSubject.close();
    await _positionSubject.close();
    await _durationSubject.close();
    await _surahGlobalPositionSubject.close();
    await _surahGlobalDurationSubject.close();
    await _surahSeekReadySubject.close();
    await _playbackModeSubject.close();
    await _playbackCompletedSubject.close();
    await _verseCompletedSubject.close();
    await _queuedSurahPlayingSubject.close();
  }

  /// Handle playback completion
  Future<void> _handlePlaybackCompleted() async {
    final currentAudio = _currentAudioSubject.value;
    if (currentAudio == null) {
      await _stop();
      return;
    }
    final mode = _playbackModeSubject.value;

    if (_isPlayingRange) {
      // A verse range never advances to another surah: repeat modes loop the
      // range, other modes stop on its last verse. No completion event is
      // emitted since listeners use it to drive surah queue advances.
      if (mode == PlaybackMode.repeatOne || mode == PlaybackMode.repeatAll) {
        if (_arriving != null) {
          await _goToLocal(0);
          await resume();
          return;
        }
        await _audioPlayer.seek(Duration.zero, index: 0);
        _handleGlobalIndexChange(0);
        await _audioPlayer.play();
        return;
      }
      _arriving = null;
      _isPlayingPlaylist = false;
      _isPlayingRange = false;
      _playerStateSubject.add(AudioPlayerState.stopped);
      _currentAudioSubject.add(null);
      _resetSurahTimeline();
      return;
    }

    if (_isPlayingPlaylist) {
      switch (mode) {
        case PlaybackMode.repeatOne:
          if (_currentPlaylist.isEmpty) {
            await _stop();
            return;
          }
          _currentPlaylistIndex = 0;
          _syncCurrentAudioAyahIndex(0);
          await _goToLocal(0);
          await resume();
          _emitSurahTimeline();
          return;
        case PlaybackMode.repeatAll:
        case PlaybackMode.shuffle:
          _playbackCompletedSubject.add(
            PlaybackCompletedEvent(audioInfo: currentAudio, playbackMode: mode),
          );
          return;
        case PlaybackMode.off:
          _playbackCompletedSubject.add(
            PlaybackCompletedEvent(audioInfo: currentAudio, playbackMode: mode),
          );
          _arriving = null;
          _isPlayingPlaylist = false;
          _playerStateSubject.add(AudioPlayerState.stopped);
          _currentAudioSubject.add(null);
          _resetSurahTimeline();
          return;
      }
    }

    if (mode == PlaybackMode.repeatOne) {
      await _audioPlayer.seek(Duration.zero);
      await _audioPlayer.play();
      _emitSurahTimeline();
      return;
    }

    _playbackCompletedSubject.add(
      PlaybackCompletedEvent(audioInfo: currentAudio, playbackMode: mode),
    );
    _playerStateSubject.add(AudioPlayerState.stopped);
    _currentAudioSubject.add(null);
    _resetSurahTimeline();
  }

  /// Internal stop method
  Future<void> _stop() async {
    _playbackRevision++;
    if (_audioPlayer.processingState != ProcessingState.idle ||
        _audioPlayer.playing) {
      await _audioPlayer.stop();
    }
    _clearPlaybackSession(clearCurrentAudio: true, emitStoppedState: true);
  }

  Future<void> _replaceCurrentPlayback() async {
    _playbackRevision++;
    await initialize();
    // Do not call `_audioPlayer.stop()` here. On iOS, just_audio's stop()
    // deactivates the AVAudioSession (via `_setPlatformActive(false)`), which
    // makes the system suspend the app between tracks when playing in the
    // background — breaking `repeat all` queue advances. `setAudioSource()`
    // performs the source swap without dropping the active session.
    _clearPlaybackSession(clearCurrentAudio: false, emitStoppedState: false);
  }

  void _clearPlaybackSession({
    required bool clearCurrentAudio,
    required bool emitStoppedState,
  }) {
    _arriving = null;
    _isPlayingPlaylist = false;
    _isPlayingRange = false;
    _currentPlaylist.clear();
    _playlistCachedDurations.clear();
    _currentPlaylistIndex = 0;
    _segments.clear();
    _currentSegmentIdx = null;
    _positionSubject.add(Duration.zero);
    _durationSubject.add(null);
    _resetSurahTimeline();

    if (clearCurrentAudio) {
      _currentAudioSubject.add(null);
    }
    if (emitStoppedState) {
      _playerStateSubject.add(AudioPlayerState.stopped);
    }
  }

  void _syncCurrentAudioAyahIndex(int ayahIndex) {
    final currentAudio = _currentAudioSubject.value;
    if (currentAudio == null || !currentAudio.isPlaylist) {
      return;
    }

    _currentAudioSubject.add(
      PlayingAudioInfo(
        surahNumber: currentAudio.surahNumber,
        ayahNumber: ayahIndex,
        reciterId: currentAudio.reciterId,
        surahName: currentAudio.surahName,
        isPlaylist: true,
        firstAyahNumber: currentAudio.firstAyahNumber,
        mode: currentAudio.mode,
      ),
    );
  }

  void _emitSurahTimeline() {
    if (!_isPlayingPlaylist) {
      final singleDuration = _durationSubject.value;
      _surahGlobalPositionSubject.add(_positionSubject.value);
      _surahGlobalDurationSubject.add(singleDuration);
      _surahSeekReadySubject.add(
        singleDuration != null && singleDuration.inMilliseconds > 0,
      );
      return;
    }

    final durations = _effectivePlaylistDurations();
    if (durations.isEmpty) {
      _resetSurahTimeline();
      return;
    }

    final total = computeTotalDuration(durations);
    final localIndex = _localIndexForCurrentPosition();
    _segmentOffset = computeGlobalPosition(
      segmentDurations: durations,
      currentIndex: localIndex,
      currentPosition: Duration.zero,
    );
    _isOffsetKnown = durations.take(localIndex).every((d) => d != null);
    _surahGlobalDurationSubject.add(total);
    _emitPosition(_positionSubject.value);
    _surahSeekReadySubject.add(total != null && total.inMilliseconds > 0);
  }

  /// Zero while the verses before this one have not come: nobody knows how
  /// long they last.
  void _emitPosition(Duration local) {
    final position = !_isPlayingPlaylist
        ? local
        : _isOffsetKnown
        ? _segmentOffset + local
        : Duration.zero;
    final total = currentSurahGlobalDuration;
    _surahGlobalPositionSubject.add(
      total != null && position > total ? total : position,
    );
  }

  int _localIndexForCurrentPosition() {
    if (isWaitingForVerse) return _currentPlaylistIndex;
    final globalIndex = _audioPlayer.currentIndex;
    final segmentIdx = _currentSegmentIdx;
    if (globalIndex != null &&
        segmentIdx != null &&
        segmentIdx < _segments.length) {
      final segment = _segments[segmentIdx];
      final relative = globalIndex - segment.startIndex;
      if (relative >= 0 && relative < segment.length) {
        return relative;
      }
    }
    return _currentPlaylistIndex;
  }

  void _resetSurahTimeline() {
    _segmentOffset = Duration.zero;
    _surahGlobalPositionSubject.add(Duration.zero);
    _surahGlobalDurationSubject.add(null);
    _surahSeekReadySubject.add(false);
  }

  List<Duration?> _sequenceDurationsNullable() {
    // Until it is done with a load, the player tells the length of the files
    // it is leaving.
    if (_loads > 0) return const [];
    final sequence = _audioPlayer.sequence;
    final segmentIdx = _currentSegmentIdx;
    if (segmentIdx == null || segmentIdx >= _segments.length) {
      return sequence.map((source) => source.duration).toList();
    }
    final segment = _segments[segmentIdx];
    return [
      for (var i = segment.startIndex; i < segment.endIndex; i++)
        i >= 0 && i < sequence.length
            ? _durationIfFile(
                sequence[i],
                segment.filePaths[i - segment.startIndex],
              )
            : null,
    ];
  }

  /// How long [source] lasts when it plays the file [path]. The player keeps
  /// its former files until the next ones are given to it: their lengths are
  /// not those of the new playlist.
  static Duration? _durationIfFile(IndexedAudioSource source, String path) =>
      source is UriAudioSource && source.uri == Uri.file(path)
      ? source.duration
      : null;

  List<Duration?> _effectivePlaylistDurations() {
    final sequenceDurations = _sequenceDurationsNullable();
    if (_playlistCachedDurations.isEmpty) {
      return sequenceDurations;
    }
    final length = _playlistCachedDurations.length;
    final merged = List<Duration?>.from(_playlistCachedDurations);

    for (var i = 0; i < length && i < sequenceDurations.length; i++) {
      final runtime = sequenceDurations[i];
      if (runtime != null &&
          runtime.inMilliseconds > 0 &&
          (merged[i] == null || merged[i]!.inMilliseconds <= 0)) {
        merged[i] = runtime;
      }
    }

    _playlistCachedDurations = List<Duration?>.from(merged);
    return merged;
  }

  List<Duration>? _playlistDurations() {
    final durations = _effectivePlaylistDurations();
    if (durations.isEmpty || durations.any((duration) => duration == null)) {
      return null;
    }
    return durations.cast<Duration>();
  }

  List<Duration?> _normalizeDurations({
    required List<Duration?>? rawDurations,
    required int expectedLength,
  }) {
    if (expectedLength <= 0) {
      return const [];
    }
    if (rawDurations == null || rawDurations.isEmpty) {
      return List<Duration?>.filled(expectedLength, null);
    }

    final normalized = List<Duration?>.filled(expectedLength, null);
    for (var i = 0; i < expectedLength && i < rawDurations.length; i++) {
      final value = rawDurations[i];
      if (value != null && value.inMilliseconds > 0) {
        normalized[i] = value;
      }
    }
    return normalized;
  }

  /// Computes a clamped seek target from a delta.
  static Duration computeSeekTarget({
    required Duration current,
    required Duration delta,
    Duration? total,
  }) {
    var target = current + delta;
    if (target.isNegative) {
      target = Duration.zero;
    }
    if (total != null && target > total) {
      target = total;
    }
    return target;
  }

  /// Sum a list of segment durations. Returns null if at least one is unknown.
  static Duration? computeTotalDuration(List<Duration?> segmentDurations) {
    if (segmentDurations.isEmpty) {
      return null;
    }
    var totalMs = 0;
    for (final duration in segmentDurations) {
      if (duration == null) {
        return null;
      }
      totalMs += duration.inMilliseconds;
    }
    return Duration(milliseconds: totalMs);
  }

  /// Computes global position from segment durations and current item offset.
  static Duration computeGlobalPosition({
    required List<Duration?> segmentDurations,
    required int currentIndex,
    required Duration currentPosition,
  }) {
    if (segmentDurations.isEmpty) {
      return Duration.zero;
    }

    final safeIndex = currentIndex.clamp(0, segmentDurations.length - 1);
    var elapsedMs = 0;
    for (var i = 0; i < safeIndex; i++) {
      final duration = segmentDurations[i];
      if (duration != null) {
        elapsedMs += duration.inMilliseconds;
      }
    }
    elapsedMs += currentPosition.inMilliseconds;
    return Duration(milliseconds: elapsedMs);
  }

  /// Maps a global target to an ayah index + offset inside that ayah.
  static SurahSeekTarget mapGlobalSeekTarget({
    required Duration target,
    required List<Duration> segmentDurations,
  }) {
    if (segmentDurations.isEmpty) {
      return const SurahSeekTarget(ayahIndex: 0, offset: Duration.zero);
    }

    final totalMs = segmentDurations.fold<int>(
      0,
      (sum, duration) => sum + duration.inMilliseconds,
    );
    final clampedMs = target.inMilliseconds.clamp(0, totalMs);

    var cursor = 0;
    for (var index = 0; index < segmentDurations.length; index++) {
      final segmentMs = segmentDurations[index].inMilliseconds;
      final segmentEnd = cursor + segmentMs;
      if (clampedMs <= segmentEnd) {
        final offsetMs = clampedMs - cursor;
        return SurahSeekTarget(
          ayahIndex: index,
          offset: Duration(milliseconds: offsetMs.clamp(0, segmentMs)),
        );
      }
      cursor = segmentEnd;
    }

    final lastIndex = segmentDurations.length - 1;
    return SurahSeekTarget(
      ayahIndex: lastIndex,
      offset: segmentDurations[lastIndex],
    );
  }

  /// Returns the next playlist index or null if playback should end.
  static int? computeNextPlaylistIndex({
    required int currentIndex,
    required int playlistLength,
    required bool repeatEnabled,
  }) {
    if (playlistLength <= 0 ||
        currentIndex < 0 ||
        currentIndex >= playlistLength) {
      return null;
    }
    if (currentIndex < playlistLength - 1) {
      return currentIndex + 1;
    }
    if (repeatEnabled) {
      return 0;
    }
    return null;
  }
}
