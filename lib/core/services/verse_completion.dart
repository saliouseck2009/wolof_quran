import '../../domain/entities/audio_mode.dart';

/// A tafsir verse played to its end by the main player.
///
/// The player publishes it without knowing who listens; the quiz builds its
/// « Après l'écoute » passages from it.
class VerseCompletedEvent {
  const VerseCompletedEvent({
    required this.surah,
    required this.ayah,
    required this.reciterId,
    required this.playbackRevision,
    this.mode = AudioMode.arabicAndWolof,
  });

  final int surah;
  final int ayah;
  final String reciterId;

  /// What was really heard, whatever the setting says.
  final AudioMode mode;

  /// Changes each time the player starts another playback, so a consumer can
  /// tell two playbacks apart.
  final int playbackRevision;

  @override
  bool operator ==(Object other) =>
      other is VerseCompletedEvent &&
      other.surah == surah &&
      other.ayah == ayah &&
      other.reciterId == reciterId &&
      other.mode == mode &&
      other.playbackRevision == playbackRevision;

  @override
  int get hashCode =>
      Object.hash(surah, ayah, reciterId, mode, playbackRevision);

  @override
  String toString() => 'VerseCompletedEvent($surah:$ayah, $reciterId)';
}

/// One surah of the player queue: tracks `[startIndex, startIndex + length)`
/// hold the verses from [firstAyah] on.
class PlaylistSpan {
  const PlaylistSpan({
    required this.surah,
    required this.reciterId,
    required this.startIndex,
    required this.length,
    required this.firstAyah,
    this.filePaths = const [],
  });

  final int surah;
  final String reciterId;
  final int startIndex;
  final int length;
  final int firstAyah;

  /// The tafsir files, named `SSS-AAA.mp3`. A full surah starts with its
  /// introduction, `SSS-000.mp3`, so the verse comes from the name when it
  /// can be read.
  final List<String> filePaths;
}

final _ayahFileName = RegExp(r'(\d{3})-(\d{3})\.[a-zA-Z0-9]+$');

/// The verse of a tafsir file named `SSS-AAA.mp3` (0 for the
/// introduction), or null for another name.
int? ayahOfTafsirFile(String path) {
  final match = _ayahFileName.firstMatch(path);
  return match == null ? null : int.parse(match.group(2)!);
}

/// The folder of the files that hold only the Wolof of a verse.
const wolofOnlyFolder = 'wolof_only';

/// The folder of the files that hold a verse of a reciter, then its Wolof.
const joinedFolder = 'joined_audio';

/// What is heard in a file of [reciterId].
AudioMode audioModeOf(String path, String reciterId) {
  if (path.contains('/$wolofOnlyFolder/')) return AudioMode.wolofOnly;
  if (reciterId == imamSarrId || path.contains('/$joinedFolder/')) {
    return AudioMode.arabicAndWolof;
  }
  return reciterId == wolofArchiveId
      ? AudioMode.wolofOnly
      : AudioMode.arabicOnly;
}

/// What is heard in the files of one surah: a verse whose Wolof could not be
/// told apart keeps its whole file among the others.
AudioMode audioModeOfSurah(List<String> paths, String reciterId) {
  final modes = {for (final path in paths) audioModeOf(path, reciterId)};
  return modes.contains(AudioMode.wolofOnly)
      ? AudioMode.wolofOnly
      : modes.first;
}

/// The verse held by the track at [globalIndex] of a queue made of [spans]
/// (a queue can cross several surahs), or null outside the queue.
({int surah, int ayah, String reciterId})? verseAtGlobalIndex(
  List<PlaylistSpan> spans,
  int globalIndex,
) {
  for (final span in spans) {
    if (globalIndex >= span.startIndex &&
        globalIndex < span.startIndex + span.length) {
      final local = globalIndex - span.startIndex;
      final named = local < span.filePaths.length
          ? ayahOfTafsirFile(span.filePaths[local])
          : null;
      return (
        surah: span.surah,
        ayah: named ?? span.firstAyah + local,
        reciterId: span.reciterId,
      );
    }
  }
  return null;
}
