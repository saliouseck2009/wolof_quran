import 'dart:developer';

import '../../core/quiz/quiz_clock.dart';
import '../entities/practice/practice_summary.dart';
import '../repositories/practice_activity_repository.dart';
import '../repositories/quiz/quiz_rules_repository.dart';

/// Counts a Mushaf page read today (with or without a reading goal).
class RecordReadingPageUseCase {
  final PracticeActivityRepository _repository;
  final QuizClock _clock;

  RecordReadingPageUseCase(this._repository, this._clock);

  Future<void> call() async {
    try {
      await _repository.addReadingPage(_clock.today());
    } catch (e) {
      // The reader must never fail because of the practice count.
      log('RecordReadingPage: not counted — $e');
    }
  }
}

/// The streak, record and week line from the days of practice.
class LoadPracticeSummaryUseCase {
  /// How far back the streak and record look.
  static const int daysBack = 400;

  final PracticeActivityRepository _repository;
  final QuizRulesRepository _rules;
  final QuizClock _clock;

  LoadPracticeSummaryUseCase(this._repository, this._rules, this._clock);

  Future<PracticeSummary> call() async {
    final today = _clock.today();
    return PracticeSummary.compute(
      practiced: await _repository.practicedDaysSince(today.addDays(-daysBack)),
      today: today,
      gracePerWeek: (await _rules.rules()).gracePerWeek,
    );
  }
}
