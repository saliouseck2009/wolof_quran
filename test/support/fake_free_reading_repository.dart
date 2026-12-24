import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/domain/entities/free_reading_day.dart';
import 'package:wolof_quran/domain/repositories/free_reading_repository.dart';

/// In-memory [FreeReadingRepository] for widget tests.
class FakeFreeReadingRepository implements FreeReadingRepository {
  final Map<LocalDate, FreeReadingDay> stored = {};

  /// Makes every access fail.
  bool broken = false;

  void _check() {
    if (broken) throw StateError('no database');
  }

  @override
  Future<List<FreeReadingDay>> days() async {
    _check();
    return stored.values.toList()..sort((a, b) => a.day.compareTo(b.day));
  }

  @override
  Future<FreeReadingDay?> day(LocalDate day) async {
    _check();
    return stored[day];
  }

  @override
  Future<FreeReadingDay?> add(
    LocalDate day, {
    int? page,
    Duration active = Duration.zero,
  }) async {
    _check();
    final before = stored[day];
    if (before == null && page == null) return null;
    return stored[day] = FreeReadingDay(
      day: day,
      pages: {...?before?.pages, ?page},
      active: (before?.active ?? Duration.zero) + active,
    );
  }

  @override
  Future<FreeReadingDay?> removePage(LocalDate day, int page) async {
    _check();
    final before = stored[day];
    if (before == null) return null;
    final pages = {...before.pages}..remove(page);
    if (pages.isEmpty) {
      stored.remove(day);
      return null;
    }
    return stored[day] = FreeReadingDay(
      day: day,
      pages: pages,
      active: before.active,
    );
  }
}
