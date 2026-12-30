import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';

import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/ayah_audio.dart';
import 'audio_coordinator.dart';
import 'quiz_recitation_player.dart';

/// The downloaded Wolof tafsir file of one verse.
typedef TafsirVerseFile = ({String path, Duration? duration});

/// The Wolof of a verse, without its recitation: from an archive that holds
/// the Wolof alone, else cut from the recording of Imam Sarr, which begins
/// with the Arabic. Null when neither is on the phone.
///
/// [filesOf] gives the verses of an archive as they are heard in a mode.
Future<TafsirVerseFile?> findWolofOfVerse(
  int ayah, {
  required Future<List<AyahAudio>> Function(String reciterId, AudioMode mode)
  filesOf,
}) async {
  for (final id in [...wolofArchiveIds, imamSarrId]) {
    for (final audio in await filesOf(id, AudioMode.wolofOnly)) {
      if (audio.ayahNumber == ayah && File(audio.localPath).existsSync()) {
        return (path: audio.localPath, duration: audio.duration);
      }
    }
  }
  return null;
}

/// Plays the Wolof tafsir of one verse from the quiz (« Réécouter le verset
/// N en wolof », « Écouter l'explication en wolof »), on the quiz player.
///
/// The tafsir is paused for the verse and stays paused afterwards: it never
/// starts again by itself.
class TafsirVersePlayer {
  TafsirVersePlayer({
    required this.findFile,
    required this.coordinator,
    required this.player,
  });

  /// The local file of a verse for the given tafsir reciter (the selected
  /// one when null), or null when the surah is not downloaded.
  final Future<TafsirVerseFile?> Function(
    int surah,
    int ayah,
    String? reciterId,
  )
  findFile;
  final AudioCoordinator coordinator;
  final QuizRecitationPlayer player;

  QuizAudioLease? _lease;

  Future<TafsirVerseFile?> file(
    int surah,
    int ayah, {
    String? reciterId,
  }) async {
    try {
      return await findFile(surah, ayah, reciterId);
    } catch (_) {
      return null;
    }
  }

  /// Plays the verse to its end. False when it is not downloaded.
  Future<bool> play(int surah, int ayah, {String? reciterId}) async {
    final found = await file(surah, ayah, reciterId: reciterId);
    if (found == null) return false;
    await stop();
    final lease = await coordinator.requestQuizAudio();
    _lease = lease;
    try {
      await player.playFiles([found.path]);
      await player.playerStateStream
          .firstWhere(
            (state) =>
                state.processingState == ProcessingState.completed ||
                state.processingState == ProcessingState.idle ||
                !identical(_lease, lease),
          )
          .timeout(const Duration(minutes: 15));
    } catch (_) {
      // A failed verse ends like a finished one: the tafsir stays paused.
    } finally {
      if (identical(_lease, lease)) _lease = null;
      await lease.release();
    }
    return true;
  }

  /// Stops the verse (the page closes).
  Future<void> stop() async {
    final lease = _lease;
    _lease = null;
    await lease?.release();
  }
}
