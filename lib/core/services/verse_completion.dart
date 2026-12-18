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
  });

  final int surah;
  final int ayah;
  final String reciterId;

  /// Changes each time the player starts another playback, so a consumer can
  /// tell two playbacks apart.
  final int playbackRevision;

  @override
  bool operator ==(Object other) =>
      other is VerseCompletedEvent &&
      other.surah == surah &&
      other.ayah == ayah &&
      other.reciterId == reciterId &&
      other.playbackRevision == playbackRevision;

  @override
  int get hashCode => Object.hash(surah, ayah, reciterId, playbackRevision);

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
  });

  final int surah;
  final String reciterId;
  final int startIndex;
  final int length;
  final int firstAyah;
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
      return (
        surah: span.surah,
        ayah: span.firstAyah + globalIndex - span.startIndex,
        reciterId: span.reciterId,
      );
    }
  }
  return null;
}
