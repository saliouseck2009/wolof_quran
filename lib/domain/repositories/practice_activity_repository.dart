import '../../core/reading/local_date.dart';
import '../entities/practice/practice_calendar.dart';

/// The days of practice: Mushaf pages read and quiz answers, by local day
/// (`daily_activity`). The quiz counts its answers itself, in the
/// transaction of each answer.
abstract class PracticeActivityRepository {
  /// Counts one more Mushaf page read on [day].
  Future<void> addReadingPage(LocalDate day);

  /// Days from [from] on with at least one page read or one answer.
  Future<Set<LocalDate>> practicedDaysSince(LocalDate from);

  /// Every day of practice and what was done; a duel counts as quiz.
  Future<Map<LocalDate, PracticeKind>> practiceKinds();
}
