import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:quran/quran.dart' as quran;

import '../../domain/entities/audio_mode.dart';
import 'audio_player_service.dart';
import 'audio_coordinator.dart';
import 'audio_notification_channel.dart';
import '../config/localization/localization_service.dart';

class QuranAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  Uri? _appArtworkUri;
  final AudioPlayerService _audioPlayerService;
  final AudioCoordinator? _coordinator;

  /// The name of a reciter of the catalogue.
  final String? Function(String reciterId)? _reciterName;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  String _languageCode = 'fr';
  bool _disposed = false;
  Timer? _durationTimer;
  Object? _lastState;
  int _mediaCount = 0;
  int _stateCount = 0;

  QuranAudioHandler(
    this._audioPlayerService, {
    AudioCoordinator? coordinator,
    String? Function(String reciterId)? reciterName,
  }) : _coordinator = coordinator,
       _reciterName = reciterName {
    unawaited(_connect());
  }

  Future<void> _connect() async {
    _languageCode = await LocalizationService.getSavedLanguageCode() ?? 'fr';
    await _prepareArtworkFile();
    if (_disposed) return;
    _subscriptions.add(
      _audioPlayerService.currentAudio.listen((_) {
        _broadcastMedia();
        _broadcastPlaybackState();
      }),
    );
    _subscriptions.add(
      _audioPlayerService.playbackEvents.listen(
        (_) => _broadcastPlaybackState(),
      ),
    );
    _subscriptions.add(
      _audioPlayerService.playerState.distinct().listen(
        (_) => _broadcastPlaybackState(),
      ),
    );
    _subscriptions.add(
      _audioPlayerService.seekEvents.listen(
        (_) => _broadcastPlaybackState(seek: true),
      ),
    );
    _subscriptions.add(
      _audioPlayerService.surahGlobalDuration.distinct().listen(
        (_) => _scheduleDuration(),
      ),
    );
  }

  /// The language of what is written on the lock screen, from the next verse
  /// on: what is being heard is left alone.
  set languageCode(String code) => _languageCode = code;

  Future<void> dispose() async {
    _disposed = true;
    _durationTimer?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
  }

  @override
  Future<void> play() async {
    if (_coordinator?.quizOwnsAudio ?? false) return;
    await _audioPlayerService.resume();
  }

  @override
  Future<void> pause() async {
    if (_coordinator?.quizOwnsAudio ?? false) {
      await _coordinator!.pauseActiveAudio();
      return;
    }
    await _audioPlayerService.pause();
  }

  @override
  Future<void> stop() async {
    await _audioPlayerService.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await _audioPlayerService.seek(position);
  }

  @override
  Future<void> skipToNext() async {
    await _audioPlayerService.skipToNextChapter();
  }

  @override
  Future<void> skipToPrevious() async {
    await _audioPlayerService.skipToPreviousChapter();
  }

  @override
  Future<void> onTaskRemoved() async {
    // Keep playback running when the app task is removed, similar to
    // dedicated audio players.
  }

  Future<void> _prepareArtworkFile() async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/quran-notification-v1.png');
      if (!await file.exists()) {
        final data = await rootBundle.load('assets/icon/notification.png');
        final temp = File('${file.path}.tmp');
        await temp.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        await temp.rename(file.path);
      }
      _appArtworkUri = file.uri;
    } on Exception catch (e) {
      debugPrint('Notification artwork: $e');
    }
  }

  void _broadcastMedia() {
    final audio = _audioPlayerService.currentPlayingAudio;
    final old = mediaItem.valueOrNull;
    if (audio == null) {
      _durationTimer?.cancel();
      if (old != null) {
        queue.add(const []);
        _publishItem(null);
      }
      return;
    }
    final item = _buildSingleMediaItem(
      currentAudio: audio,
      baseSurahName: _normalizedSurahName(audio),
      reciterLabel: [
        _reciterLabel(audio.reciterId),
        ?_modeLabel(audio),
      ].join(' · '),
    );
    if (old != null &&
        old.id == item.id &&
        old.title == item.title &&
        old.artist == item.artist &&
        old.album == item.album &&
        old.artUri == item.artUri &&
        mapEquals(old.extras, item.extras)) {
      return;
    }
    _durationTimer?.cancel();
    _durationTimer = null;
    queue.add([item]);
    _publishItem(item);
    _scheduleDuration();
  }

  void _scheduleDuration() {
    final item = mediaItem.valueOrNull;
    if (item == null ||
        item.duration != null ||
        _durationTimer?.isActive == true ||
        _audioPlayerService.currentSurahGlobalDuration == null) {
      return;
    }
    _durationTimer = Timer(const Duration(milliseconds: 500), () {
      final duration = _audioPlayerService.currentSurahGlobalDuration;
      if (identical(item, mediaItem.valueOrNull) &&
          duration != null &&
          duration > Duration.zero) {
        _publishItem(item.copyWith(duration: duration));
      }
    });
  }

  void _publishItem(MediaItem? item) {
    mediaItem.add(item);
    if (kDebugMode) {
      debugPrint(
        'audio mediaItem #${++_mediaCount} id=${item?.id} duration=${item?.duration}',
      );
    }
  }

  void _broadcastPlaybackState({bool seek = false}) {
    final playerState = _audioPlayerService.currentPlayerState;
    final track = mediaItem.valueOrNull?.id;
    final isPlaying = track != null && _audioPlayerService.nativePlaying;
    final canSkipPrevious = _audioPlayerService.canGoToPreviousChapter;
    final canSkipNext = _audioPlayerService.canGoToNextChapter;

    final stage = track == null
        ? AudioProcessingState.idle
        : switch (_audioPlayerService.processingState) {
            ProcessingState.buffering => AudioProcessingState.buffering,
            ProcessingState.completed => AudioProcessingState.completed,
            _ => _mapProcessingState(playerState),
          };
    final key = (
      stage,
      isPlaying,
      canSkipPrevious,
      canSkipNext,
      track,
      _audioPlayerService.speed,
    );
    if (!seek && _lastState == key) return;
    _lastState = key;
    final controls = <MediaControl>[
      if (canSkipPrevious) MediaControl.skipToPrevious,
      if (isPlaying) MediaControl.pause else MediaControl.play,
      if (canSkipNext) MediaControl.skipToNext,
    ];

    final compactActionIndices = <int>[];
    if (canSkipPrevious) {
      compactActionIndices.add(0);
    }
    compactActionIndices.add(canSkipPrevious ? 1 : 0);
    if (canSkipNext) {
      compactActionIndices.add(canSkipPrevious ? 2 : 1);
    }

    final position = _audioPlayerService.notificationPosition;
    if (kDebugMode) {
      debugPrint(
        'audio playbackState #${++_stateCount} id=$track state=$stage seek=$seek',
      );
    }
    playbackState.add(
      PlaybackState(
        controls: controls,
        androidCompactActionIndices: compactActionIndices,
        systemActions: const <MediaAction>{MediaAction.seek},
        processingState: stage,
        playing: isPlaying,
        updatePosition: position,
        bufferedPosition: position,
        speed: _audioPlayerService.speed,
        queueIndex: track == null ? null : 0,
      ),
    );
  }

  MediaItem _buildSingleMediaItem({
    required PlayingAudioInfo currentAudio,
    required String baseSurahName,
    required String reciterLabel,
  }) {
    final ayahNumber = currentAudio.isPlaylist
        ? null
        : currentAudio.verseNumber;
    final title = ayahNumber == null
        ? '${currentAudio.surahNumber} $baseSurahName'
        : '${currentAudio.surahNumber} $baseSurahName • ${_verseLabel()} $ayahNumber';

    return MediaItem(
      id:
          'surah_${currentAudio.surahNumber}_ayah_${ayahNumber ?? 0}'
          '_reciter_${currentAudio.reciterId}',
      title: title,
      artist: reciterLabel,
      album: appNameIn(_languageCode),
      artUri: _appArtworkUri,
      extras: <String, dynamic>{
        'surahNumber': currentAudio.surahNumber,
        if (ayahNumber != null) 'ayahNumber': ayahNumber,
        if (currentAudio.isPlaylist) 'firstAyah': currentAudio.firstAyahNumber,
        if (currentAudio.isPlaylist)
          'length': _audioPlayerService.currentPlaylistLength,
        'reciterId': currentAudio.reciterId,
        'isPlaylist': currentAudio.isPlaylist,
      },
    );
  }

  String _normalizedSurahName(PlayingAudioInfo audio) {
    try {
      switch (_languageCode) {
        case 'ar':
          return quran.getSurahNameArabic(audio.surahNumber);
        case 'en':
          return quran.getSurahNameEnglish(audio.surahNumber);
        case 'fr':
        default:
          return quran.getSurahNameFrench(audio.surahNumber);
      }
    } catch (_) {
      switch (_languageCode) {
        case 'ar':
          return 'سورة ${audio.surahNumber}';
        case 'en':
          return 'Surah ${audio.surahNumber}';
        case 'fr':
        default:
          return 'Sourate ${audio.surahNumber}';
      }
    }
  }

  String _verseLabel() {
    switch (_languageCode) {
      case 'ar':
        return 'آية';
      case 'en':
        return 'Ayah';
      case 'fr':
      default:
        return 'Verset';
    }
  }

  /// Nothing for the usual recordings of Imam Sarr.
  String? _modeLabel(PlayingAudioInfo audio) {
    final (french, english, arabic) = switch (audio.mode) {
      AudioMode.wolofOnly => ('Wolof seul', 'Wolof only', 'الولوفية فقط'),
      AudioMode.arabicOnly => ('Coran seul', 'Quran only', 'القرآن فقط'),
      AudioMode.arabicAndWolof => (
        'Coran et wolof',
        'Quran and Wolof',
        'القرآن والولوفية',
      ),
    };
    if (audio.reciterId == imamSarrId &&
        audio.mode == AudioMode.arabicAndWolof) {
      return null;
    }
    return switch (_languageCode) {
      'ar' => arabic,
      'en' => english,
      _ => french,
    };
  }

  String _reciterLabel(String reciterId) =>
      reciterId == imamSarrId || reciterId == wolofArchiveId
      ? 'Imam Sarr'
      : _reciterName?.call(reciterId) ?? reciterId;

  AudioProcessingState _mapProcessingState(AudioPlayerState state) {
    switch (state) {
      case AudioPlayerState.loading:
        return AudioProcessingState.loading;
      case AudioPlayerState.playing:
      case AudioPlayerState.paused:
        return AudioProcessingState.ready;
      case AudioPlayerState.error:
        return AudioProcessingState.error;
      case AudioPlayerState.stopped:
      case AudioPlayerState.idle:
        return AudioProcessingState.idle;
    }
  }
}
