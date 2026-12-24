import 'package:equatable/equatable.dart';

import '../../core/reading/local_date.dart';

/// What was read in the mushaf on one day without following a goal.
class FreeReadingDay extends Equatable {
  final LocalDate day;

  /// Pages read that day: each counts once, however often it is read again.
  final Set<int> pages;

  /// Time spent reading them.
  final Duration active;

  const FreeReadingDay({
    required this.day,
    required this.pages,
    this.active = Duration.zero,
  });

  @override
  List<Object?> get props => [day, pages, active];
}
