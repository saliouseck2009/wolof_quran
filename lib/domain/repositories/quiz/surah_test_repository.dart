import 'package:equatable/equatable.dart';

import '../../entities/quiz/surah_test.dart';

/// What was played of one test.
class SurahTestResult extends Equatable {
  final SurahTestPart part;
  final int attempts;
  final int lastScore;
  final int bestScore;
  final int questionCount;
  final DateTime? firstPassedAt;

  /// Missed: its mistakes are read again before the next try.
  final bool reviewPending;

  const SurahTestResult({
    required this.part,
    required this.attempts,
    required this.lastScore,
    required this.bestScore,
    required this.questionCount,
    required this.firstPassedAt,
    required this.reviewPending,
  });

  bool get passed => firstPassedAt != null;

  @override
  List<Object?> get props => [
    part,
    attempts,
    lastScore,
    bestScore,
    questionCount,
    firstPassedAt,
    reviewPending,
  ];
}

/// Results of the surah tests, read from what the answers recorded.
abstract class SurahTestRepository {
  /// Results of the tests of [surah].
  Future<List<SurahTestResult>> results(int surah);

  /// When each surah medal was earned.
  Future<Map<int, DateTime>> medals();

  /// Verses seen in a test (`67:3`) and when they first were.
  Future<Map<String, DateTime>> discoveredVerses();

  /// The mistakes of [part] were read again.
  Future<void> markReviewed(SurahTestPart part);
}
