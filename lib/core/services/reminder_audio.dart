import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_coordinator.dart';
import 'quiz_recitation_player.dart';
import 'tafsir_verse_player.dart';

/// Sound of the reminders and invocations: the recitation of a
/// passage, and the Wolof tafsir of its verses.
///
/// Both play on the quiz player through the [AudioCoordinator], so the
/// tafsir reader is paused and gets its place back afterwards.
abstract class ReminderAudio {
  /// What plays now: `recitation:<card id>` or `tafsir:<surah>:<ayah>`;
  /// null when nothing plays.
  ValueListenable<String?> get playing;

  /// How much of the file that plays was heard, from 0 to 1.
  ValueListenable<double> get heard;

  /// Plays verses [start] to [end] one after the other, downloading the
  /// missing ones. False when one of them cannot be had.
  Future<bool> playRecitation(String key, int surah, int start, int end);

  /// The downloaded tafsir of a verse, or null when its surah is not
  /// downloaded.
  Future<TafsirVerseFile?> tafsirFile(int surah, int ayah);

  /// Plays the tafsir of a verse. False when it is not downloaded.
  Future<bool> playTafsir(int surah, int ayah);

  /// Stops whatever plays (a screen closes).
  Future<void> stop();
}

class DefaultReminderAudio implements ReminderAudio {
  DefaultReminderAudio({
    required this.verses,
    required this.coordinator,
    required this.player,
    required this.tafsir,
  });

  /// The recitation files of a passage, null when one is missing; null
  /// itself when the recitation service is not ready yet.
  final Future<List<File>?> Function(int surah, int start, int end)? Function()
  verses;
  final AudioCoordinator coordinator;
  final QuizRecitationPlayer player;
  final TafsirVersePlayer tafsir;

  final ValueNotifier<String?> _playing = ValueNotifier(null);
  final ValueNotifier<double> _heard = ValueNotifier(0);
  StreamSubscription<Duration>? _position;
  QuizAudioLease? _lease;

  @override
  ValueListenable<String?> get playing => _playing;

  @override
  ValueListenable<double> get heard => _heard;

  void _follow() {
    _unfollow();
    _position = player.positionStream.listen((position) {
      final total = player.duration?.inMilliseconds ?? 0;
      // The former sound still gives its place while this one loads.
      if (total > 0 && player.isPlaying) {
        _heard.value = (position.inMilliseconds / total).clamp(0.0, 1.0);
      }
    });
  }

  void _unfollow() {
    unawaited(_position?.cancel());
    _position = null;
    _heard.value = 0;
  }

  @override
  Future<bool> playRecitation(String key, int surah, int start, int end) async {
    await stop();
    final excerpt = verses();
    if (excerpt == null) return false;
    _playing.value = 'recitation:$key';
    final List<File>? files;
    try {
      files = await excerpt(surah, start, end);
    } catch (_) {
      _playing.value = null;
      return false;
    }
    if (files == null || files.isEmpty) {
      _playing.value = null;
      return false;
    }
    if (_playing.value != 'recitation:$key') return true;
    final lease = await coordinator.requestQuizAudio();
    // Stopped while the audio was being handed over.
    if (_playing.value != 'recitation:$key') {
      await lease.release();
      return true;
    }
    _lease = lease;
    _follow();
    unawaited(_playUntilDone(lease, files.map((f) => f.path).toList()));
    return true;
  }

  Future<void> _playUntilDone(QuizAudioLease lease, List<String> paths) async {
    try {
      await player.playFiles(paths);
      await player.playerStateStream
          .firstWhere(
            (state) =>
                state.processingState == ProcessingState.completed ||
                !identical(_lease, lease),
          )
          .timeout(const Duration(minutes: 30));
    } catch (_) {
      // A failed passage ends like a finished one.
    } finally {
      if (identical(_lease, lease)) {
        _lease = null;
        _unfollow();
        _playing.value = null;
        await player.stop();
      }
      await lease.release();
    }
  }

  @override
  Future<TafsirVerseFile?> tafsirFile(int surah, int ayah) =>
      tafsir.file(surah, ayah);

  @override
  Future<bool> playTafsir(int surah, int ayah) async {
    await stop();
    final key = 'tafsir:$surah:$ayah';
    _playing.value = key;
    _follow();
    final found = await tafsir.play(surah, ayah);
    if (_playing.value == key) {
      _unfollow();
      _playing.value = null;
    }
    return found;
  }

  @override
  Future<void> stop() async {
    _unfollow();
    _playing.value = null;
    final lease = _lease;
    _lease = null;
    if (lease != null) {
      await player.stop();
      await lease.release();
    }
    await tafsir.stop();
  }
}
