import '../../../core/reading/local_date.dart';
import '../../entities/quiz/performance.dart';

/// The figures of the quiz, counted from its answers. Read only: there is no
/// table of totals.
abstract class PerformanceRepository {
  /// Figures from [from] on, of everything without it.
  Future<AnswerFigures> figures({LocalDate? from});

  /// First answers in game from [from] on, by day; the days without any are
  /// absent.
  Future<Map<LocalDate, int>> questionsPerDay(LocalDate from);

  /// Rounds of stories finished from [from] on, by round id.
  Future<Map<String, int>> finishedManches(LocalDate from);

  Future<int> masteredCards();

  /// Duels won by the owner of the phone; a draw is not won.
  Future<int> duelsWon();
}
