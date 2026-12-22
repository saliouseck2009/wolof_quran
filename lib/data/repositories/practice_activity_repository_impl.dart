import '../../core/reading/local_date.dart';
import '../../domain/entities/practice/practice_calendar.dart';
import '../../domain/repositories/practice_activity_repository.dart';
import '../datasources/daily_activity_local_data_source.dart';

class PracticeActivityRepositoryImpl implements PracticeActivityRepository {
  final DailyActivityLocalDataSource _local;

  PracticeActivityRepositoryImpl(this._local);

  @override
  Future<void> addReadingPage(LocalDate day) => _local.addReadingPage(day);

  @override
  Future<Set<LocalDate>> practicedDaysSince(LocalDate from) =>
      _local.practicedDaysSince(from);

  @override
  Future<Map<LocalDate, PracticeKind>> practiceKinds() =>
      _local.practiceKinds();
}
