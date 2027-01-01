import 'package:clock/clock.dart';
import 'package:quran/quran.dart' as quran;

import '../services/audio_player_service.dart';
import '../services/verse_completion.dart';
import 'analytics.dart';

/// Measures what is listened to in the tafsir player, and for how long
/// (pauses left out).
class AudioAnalytics {
  /// A pause may be the last thing heard of before the system closes the app.
  static const Duration minimumAtPause = Duration(seconds: 10);

  /// A long surah is reported on the way.
  static const Duration reportEvery = Duration(minutes: 5);

  final AnalyticsService Function() _service;
  final bool Function() _isRange;

  PlayingAudioInfo? _current;
  String _kind = 'surah';
  bool _started = false;
  Stopwatch _listened = clock.stopwatch();
  AudioPlayerState _state = AudioPlayerState.idle;

  /// Seconds of this listening already sent with `audio_progress`.
  int _reported = 0;

  /// The verses heard to their end, and the playback they belong to.
  final Set<int> _heard = {};
  (int, int, String)? _heardIn;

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
      if (state == AudioPlayerState.paused) _report(minimumAtPause);
    }
  }

  void onVerseCompleted(VerseCompletedEvent event) {
    _report(reportEvery);
    final playback = (event.playbackRevision, event.surah, event.reciterId);
    if (_heardIn != playback) _heard.clear();
    _heardIn = playback;
    // The introduction of a surah is not a verse.
    if (event.ayah > 0) _heard.add(event.ayah);
    if (_kind != 'surah' || event.ayah != quran.getVerseCount(event.surah)) {
      return;
    }
    _service().logEvent(AnalyticsEvents.audioSurahComplete, {
      ...surahParameters(event.surah),
      'reciter': event.reciterId,
      'mode': event.mode.key,
      'verses': _heard.length,
    });
    // The same surah again, in repeat mode, is counted from its start.
    _heard.clear();
  }

  void _onPlaying() {
    final current = _current;
    if (current == null || _state != AudioPlayerState.playing) return;
    _listened.start();
    if (_started) return;
    _started = true;
    _service().logEvent(AnalyticsEvents.audioStart, _parameters(current));
  }

  /// Sends the time listened since the last report, once it reaches [least].
  void _report(Duration least) {
    final current = _current;
    final seconds = _listened.elapsed.inSeconds - _reported;
    if (current == null || !_started || seconds < least.inSeconds) return;
    _reported += seconds;
    _service().logEvent(AnalyticsEvents.audioProgress, {
      ..._parameters(current),
      'seconds': seconds,
    });
  }

  void _end() {
    final current = _current;
    _listened.stop();
    _report(const Duration(seconds: 1));
    if (current != null && _started) {
      _service().logEvent(AnalyticsEvents.audioSession, {
        ..._parameters(current),
        'seconds': _listened.elapsed.inSeconds,
      });
    }
    _started = false;
    _reported = 0;
    _listened = clock.stopwatch();
  }

  Map<String, Object?> _parameters(PlayingAudioInfo info) => {
    ...surahParameters(info.surahNumber),
    'reciter': info.reciterId,
    'mode': info.mode.key,
    'kind': _kind,
  };
}
