import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/reading/local_date.dart';
import '../../domain/entities/free_reading_day.dart';
import '../../domain/repositories/free_reading_repository.dart';

/// The pages read today without following a goal.
class FreeReadingState extends Equatable {
  final LocalDate day;
  final Set<int> pages;

  const FreeReadingState({required this.day, this.pages = const {}});

  @override
  List<Object?> get props => [day, pages];
}

/// Counts what is read in the mushaf in free reading. The reader must never
/// fail because of this count: a write that fails is only logged.
class FreeReadingCubit extends Cubit<FreeReadingState> {
  final FreeReadingRepository _repository;
  final LocalDate Function() _today;

  FreeReadingCubit({
    required FreeReadingRepository repository,
    LocalDate Function()? today,
  }) : _repository = repository,
       _today = today ?? LocalDate.today,
       super(FreeReadingState(day: (today ?? LocalDate.today)()));

  /// Reads today's pages again, e.g. after midnight.
  Future<void> load() => _run(_repository.day);

  /// Whether [page] already counts for today.
  bool isCounted(int page) =>
      state.day == _today() && state.pages.contains(page);

  /// Counts [page] for today, with the reading time [active].
  Future<void> addPage(int page, {Duration active = Duration.zero}) =>
      _run((day) => _repository.add(day, page: page, active: active));

  /// Adds reading time to a day that already has a page read.
  Future<void> addTime(Duration active) async {
    if (active > Duration.zero) {
      await _run((day) => _repository.add(day, active: active));
    }
  }

  Future<void> removePage(int page) =>
      _run((day) => _repository.removePage(day, page));

  Future<void> _run(
    Future<FreeReadingDay?> Function(LocalDate day) action,
  ) async {
    final day = _today();
    try {
      final stored = await action(day);
      if (!isClosed) {
        emit(FreeReadingState(day: day, pages: stored?.pages ?? const {}));
      }
    } catch (e) {
      log('FreeReadingCubit: not counted — $e');
    }
  }
}
