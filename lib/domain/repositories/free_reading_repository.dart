import '../../core/reading/local_date.dart';
import '../entities/free_reading_day.dart';

/// Pages read in the mushaf without following a goal, day by day.
abstract class FreeReadingRepository {
  /// Every day with at least one page, oldest first.
  Future<List<FreeReadingDay>> days();

  /// `null` when nothing was read freely on [day].
  Future<FreeReadingDay?> day(LocalDate day);

  /// Adds [page] and the reading time [active] to [day], and returns the day
  /// as stored. Time alone does not open a day: without a page read, nothing
  /// is kept and the result is `null`.
  Future<FreeReadingDay?> add(
    LocalDate day, {
    int? page,
    Duration active = Duration.zero,
  });

  /// Takes [page] back. A day left without a page is forgotten; the result is
  /// then `null`.
  Future<FreeReadingDay?> removePage(LocalDate day, int page);
}
