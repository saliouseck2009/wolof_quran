import '../../../core/services/tafsir_verse_player.dart';
import '../../../domain/entities/quiz/listening_passage.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/repositories/quiz/listening_passage_repository.dart';
import '../../../domain/usecases/quiz/after_listening_usecases.dart';
import '../../../service_locator.dart';

/// What « Après l'écoute » needs besides [QuizServices]: registered in the
/// service locator, replaced by fakes in tests.
class AfterListeningServices {
  AfterListeningServices({
    required this.tracker,
    required this.passages,
    required this.start,
    required this.complete,
    required this.resumeTafsir,
    this.verses,
  });

  final AfterListeningTracker tracker;
  final ListeningPassageRepository passages;
  final StartAfterListeningUseCase start;
  final CompleteAfterListeningUseCase complete;

  /// « Reprendre l'écoute au verset N »: plays the tafsir from the verse
  /// after the passage. False when the surah cannot be played.
  final Future<bool> Function(ListeningPassage passage) resumeTafsir;

  /// Plays one verse of the tafsir; null when audio is unavailable (tests).
  final TafsirVersePlayer? verses;

  static AfterListeningServices get registered =>
      locator<AfterListeningServices>();

  /// Null when the quiz is not set up (the reader works without it).
  static AfterListeningServices? get maybeRegistered =>
      locator.isRegistered<AfterListeningServices>()
      ? locator<AfterListeningServices>()
      : null;

  Future<(QuizSession, ListeningPassage)> startGame(String passageId) async {
    final result = await start(passageId);
    await tracker.refresh();
    return result;
  }
}
