import 'package:clock/clock.dart';
import 'package:quran/quran.dart' as quran;

import '../services/audio_player_service.dart';
import '../services/verse_completion.dart';
import 'analytics.dart';

/// Measures what is listened to in the tafsir player, and for how long
/// (pauses left out).
class AudioAnalytics {
  final AnalyticsService Function() _service;
  final bool Function() _isRange;

  PlayingAudioInfo? _current;
  String _kind = 'surah';
  bool _started = false;
  Stopwatch _listened = clock.stopwatch();
  AudioPlayerState _state = AudioPlayerState.idle;

  AudioAnalytics({
    required bool Function() isRange,
    AnalyticsService Function()? service,
  }) : _isRange = isRange,
       _service = service ?? (() => analytics);

  /// Follows [player] for the life of the app.
  static void follow(AudioPlayerService player) {
    final tracker = AudioAnalytics(isRange: () => player.isPlayingRange);
    player.currentAudio.listen(tracker.onAudio);
    player.playerState.listen(tracker.onState);
    player.verseCompleted.listen(tracker.onVerseCompleted);
  }

  void onAudio(PlayingAudioInfo? info) {
    final kind = info == null || !info.isPlaylist
        ? 'verse'
        : (_isRange() ? 'range' : 'surah');
    final current = _current;
    // The same surah moving to its next verse.
    if (info != null &&
        current != null &&
        info.surahNumber == current.surahNumber &&
        info.reciterId == current.reciterId &&
        info.mode == current.mode &&
        kind == _kind) {
      return;
    }
    _end();
    _current = info;
    _kind = kind;
    _onPlaying();
  }

  void onState(AudioPlayerState state) {
    _state = state;
    if (state == AudioPlayerState.playing) {
      _onPlaying();
    } else {
      _listened.stop();
    }
  }

  void onVerseCompleted(VerseCompletedEvent event) {
    if (_kind != 'surah' || event.ayah != quran.getVerseCount(event.surah)) {
      return;
    }
    _service().logEvent(AnalyticsEvents.audioSurahComplete, {
      'surah': event.surah,
      'reciter': event.reciterId,
      'mode': event.mode.key,
    });
  }

  void _onPlaying() {
    final current = _current;
    if (current == null || _state != AudioPlayerState.playing) return;
    _listened.start();
    if (_started) return;
    _started = true;
    _service().logEvent(AnalyticsEvents.audioStart, _parameters(current));
  }

  void _end() {
    final current = _current;
    _listened.stop();
    if (current != null && _started) {
      _service().logEvent(AnalyticsEvents.audioSession, {
        ..._parameters(current),
        'seconds': _listened.elapsed.inSeconds,
      });
    }
    _started = false;
    _listened = clock.stopwatch();
  }

  Map<String, Object?> _parameters(PlayingAudioInfo info) => {
    'surah': info.surahNumber,
    'reciter': info.reciterId,
    'mode': info.mode.key,
    'kind': _kind,
  };
}
