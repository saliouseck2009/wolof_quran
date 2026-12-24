import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/numbers_usecases.dart';

import 'quiz_game_harness.dart';

/// Plays the numbers of the surahs without the screens.
extension NumbersPlay on QuizGameHarness {
  /// Plays [started] to its end; [right] decides each answer.
  Future<QuizSession> playNumbers(
    QuizSession? started, {
    bool Function(QuizItem item)? right,
  }) async {
    var session = started!;
    while (session.current != null) {
      session = (await answer(
        session,
        correct: right?.call(session.items[session.current!.itemIndex]) ?? true,
        recorder: numbers.record,
      )).session;
    }
    return session;
  }

  Future<void> discoverNumbers(NumberGroup group) => masteryRepository.discover(
    [for (final surah in group.surahs) KnowledgeKey.surahNumber(surah)],
  );

  Future<QuizSession> learnNumbers(NumberGroup group) async {
    await discoverNumbers(group);
    return playNumbers(await numbers.start.practice(group));
  }

  /// Every number that waits today, twenty at a time.
  Future<void> confirmNumbers() async {
    while (true) {
      final session = await numbers.start.confirm();
      if (session == null) return;
      await playNumbers(session);
    }
  }
}
