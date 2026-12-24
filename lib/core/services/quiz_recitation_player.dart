import 'dart:async';
import 'dart:developer';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_coordinator.dart';

/// Recitation playback has no media notification; the tafsir keeps that role.
class QuizRecitationPlayer implements QuizAudioPort {
  QuizRecitationPlayer();

  AudioPlayer? _player;
  StreamSubscription<AudioInterruptionEvent>? _interruption;
  StreamSubscription<void>? _noisy;

  AudioPlayer get _activePlayer => _player ??= AudioPlayer();

  Stream<Duration> get positionStream => _activePlayer.positionStream;
  Stream<PlayerState> get playerStateStream => _activePlayer.playerStateStream;
  Duration? get duration => _player?.duration;

  /// A verse is heard, or about to be.
  bool get isPlaying => switch (_player) {
    final player? =>
      player.playing &&
          player.processingState != ProcessingState.completed &&
          player.processingState != ProcessingState.idle,
    null => false,
  };

  Future<void> playFiles(List<String> paths) async {
    if (paths.isEmpty) throw ArgumentError.value(paths, 'paths');
    final session = await AudioSession.instance;
    _interruption ??= session.interruptionEventStream.listen((event) {
      if (event.begin) unawaited(pause());
    });
    _noisy ??= session.becomingNoisyEventStream.listen((_) {
      unawaited(pause());
    });
    await _activePlayer.setAudioSources(
      paths.map(AudioSource.file).toList(),
      initialIndex: 0,
      initialPosition: Duration.zero,
    );
    // `play()` completes when playback ends; callers need control as soon as
    // the excerpt is ready so they can keep the question interactive.
    unawaited(
      _activePlayer.play().onError((error, stack) {
        log('Quiz recitation failed', error: error, stackTrace: stack);
      }),
    );
  }

  @override
  Future<void> pause() async {
    await _player?.pause();
  }

  @override
  Future<void> stop() async {
    await _player?.stop();
  }

  Future<void> dispose() async {
    await _interruption?.cancel();
    await _noisy?.cancel();
    await _player?.dispose();
    _player = null;
  }
}
