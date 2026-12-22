import 'dart:math';

import '../../../core/quiz/quiz_clock.dart';
import '../../entities/quiz/duel_match.dart';
import '../../entities/quiz/progress/knowledge_key.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/duel_repository.dart';
import '../../repositories/quiz/recits_repository.dart';
import '../../repositories/quiz/surah_facts_repository.dart';
import 'question_pool.dart';

/// Draws the questions of a duel. They are not a game of the quiz: nothing
/// is saved.
class DrawDuelUseCase {
  /// Characters of a question with its answers that fit half a screen.
  static const int longestQuestion = 200;

  final RecitsRepository _recits;
  final SurahFactsRepository _facts;
  final Random _random;

  DrawDuelUseCase(this._recits, this._facts, {Random? random})
    : _random = random ?? Random();

  /// [count] questions of [theme]; those already [seen] come last.
  Future<List<QuizItem>> call({
    required QuestionTheme theme,
    required int count,
    Set<KnowledgeKey> seen = const {},
  }) async {
    final pool = QuestionPool.of(
      await _recits.catalog(),
      await _facts.catalog() ?? (throw StateError('No sourates pack')),
    );
    final items = <QuizItem>[];
    for (final question in pool.draw(
      theme: theme,
      count: pool.questions.length,
      last: seen,
      random: _random,
    )) {
      if (items.length == count) break;
      final item = question.build(_random);
      if (_length(item) <= longestQuestion) items.add(item);
    }
    return items;
  }

  static int _length(QuizItem item) => item.choices.fold(
    item.question.length,
    (sum, choice) => sum + choice.text.length,
  );
}

/// Keeps a finished duel: the day counts, nothing else of the progress
/// changes.
class SaveDuelUseCase {
  final DuelRepository _duels;
  final QuizClock _clock;

  SaveDuelUseCase(this._duels, this._clock);

  Future<void> call({
    required String id,
    required QuestionTheme theme,
    required DuelMatch match,
  }) async {
    if (match.phase != DuelPhase.finished) {
      throw StateError('Only a finished duel is kept');
    }
    await _duels.save(
      DuelRecord(
        id: id,
        playedAt: _clock.nowUtc(),
        localDate: _clock.today(),
        theme: theme.id,
        questionCount: match.items.length,
        scores: (match.score(DuelPlayer.one), match.score(DuelPlayer.two)),
        correct: (match.correct(DuelPlayer.one), match.correct(DuelPlayer.two)),
      ),
    );
  }
}
