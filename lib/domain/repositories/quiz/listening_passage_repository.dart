import '../../entities/quiz/listening_passage.dart';

abstract class ListeningPassageRepository {
  /// The latest passage waiting for its questions, if any.
  Future<ListeningPassage?> latestPending();

  Future<ListeningPassage?> passage(String id);

  /// Inserts or replaces the passage.
  Future<void> save(ListeningPassage passage);

  /// Removes the pending passages other than [keepId]: a new card replaces
  /// an older one.
  Future<void> deletePendingExcept(String keepId);

  /// When the last card was made, for the 30 minutes between two cards.
  Future<DateTime?> lastCreatedAt();

  /// `surah:ayah` of the `epreuve` questions answered since [since].
  Future<Set<String>> versesAskedSince(DateTime since);
}
