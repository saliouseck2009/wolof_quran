import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_coordinator.dart';
import 'quiz_recitation_player.dart';

/// Plays one file of the quiz at a time, and tells which and how far.
abstract class QuizClipPlayer {
  /// The id given to [play], null when nothing plays.
  ValueListenable<String?> get playing;

  /// How much of it was heard, from 0 to 1.
  ValueListenable<double> get heard;

  /// Plays the file at [path] instead of what is playing. False when it
  /// cannot be read.
  Future<bool> play(String id, String path);

  /// Stops [id], or whatever plays when null.
  Future<void> stop([String? id]);
}

/// On the player of the recitations, through the [AudioCoordinator]: the
/// tafsir reader is paused and keeps its place.
class DefaultQuizClipPlayer implements QuizClipPlayer {
  DefaultQuizClipPlayer({required this.coordinator, required this.player});

  final AudioCoordinator coordinator;
  final QuizRecitationPlayer player;

  final ValueNotifier<String?> _playing = ValueNotifier(null);
  final ValueNotifier<double> _heard = ValueNotifier(0);

  /// Grows with each clip asked for: what a former one still has to do is
  /// then dropped.
  int _turn = 0;
  QuizAudioLease? _lease;
  StreamSubscription<Duration>? _position;
  StreamSubscription<PlayerState>? _state;

  @override
  ValueListenable<String?> get playing => _playing;

  @override
  ValueListenable<double> get heard => _heard;

  @override
  Future<bool> play(String id, String path) async {
    final turn = ++_turn;
    _unfollow();
    _heard.value = 0;
    _playing.value = id;
    final lease = await coordinator.requestQuizAudio();
    if (turn != _turn) {
      await lease.release();
      return true;
    }
    // Only now: the audio stays with the quiz from a clip to the next.
    final former = _lease;
    _lease = lease;
    await former?.release();
    try {
      await player.playFiles([path]);
    } catch (_) {
      // Another clip, or a stop, interrupts the loading of this one.
      if (turn != _turn) return true;
      await stop();
      return false;
    }
    if (turn != _turn) return true;
    _position = player.positionStream.listen((position) {
      final total = player.duration?.inMilliseconds ?? 0;
      if (total > 0) {
        _heard.value = (position.inMilliseconds / total).clamp(0.0, 1.0);
      }
    });
    // The end, a call, or headphones taken off.
    _state = player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed ||
          !state.playing) {
        unawaited(stop());
      }
    });
    return true;
  }

  void _unfollow() {
    unawaited(_position?.cancel());
    unawaited(_state?.cancel());
    _position = null;
    _state = null;
  }

  @override
  Future<void> stop([String? id]) async {
    if (id != null && _playing.value != id) return;
    _turn++;
    _unfollow();
    _playing.value = null;
    _heard.value = 0;
    final lease = _lease;
    _lease = null;
    await lease?.release();
  }
}
