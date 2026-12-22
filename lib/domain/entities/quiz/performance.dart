import 'package:equatable/equatable.dart';

import '../../../core/reading/local_date.dart';
import '../practice/practice_summary.dart';
import 'recits_catalog.dart';

/// Answers over a period.
class AnswerFigures extends Equatable {
  /// First answers in game; the revision and the duels are not in it.
  final int questions;

  /// Of [questions], found without any help.
  final int alone;

  /// Right at the first try in a revision.
  final int recovered;

  const AnswerFigures({this.questions = 0, this.alone = 0, this.recovered = 0});

  /// « trouvées du premier coup », null without any answer.
  int? get alonePercent =>
      questions == 0 ? null : (alone * 100 / questions).round();

  @override
  List<Object?> get props => [questions, alone, recovered];
}

/// Everything Mes performances shows. The figures of a game that is
/// switched off are null.
class Performance extends Equatable {
  final PracticeSummary practice;
  final LocalDate weekStart;
  final AnswerFigures week;
  final AnswerFigures total;

  /// The story played most this week, and its rounds finished.
  final ({Recit recit, int count})? weekStory;

  final int masteredCards;
  final int medalsEarned;
  final int medalCount;
  final int? completedSurahs;

  /// Best score of the challenge with lives; 0 before the first one.
  final int? challengeRecord;
  final int? duelsWon;

  const Performance({
    required this.practice,
    required this.weekStart,
    required this.week,
    required this.total,
    required this.weekStory,
    required this.masteredCards,
    required this.medalsEarned,
    required this.medalCount,
    required this.completedSurahs,
    required this.challengeRecord,
    required this.duelsWon,
  });

  LocalDate get weekEnd => weekStart.addDays(6);

  /// No day of practice yet: FunPerfVide.
  bool get isEmpty => practice.totalDays == 0;

  @override
  List<Object?> get props => [
    practice,
    weekStart,
    week,
    total,
    weekStory?.recit.id,
    weekStory?.count,
    masteredCards,
    medalsEarned,
    medalCount,
    completedSurahs,
    challengeRecord,
    duelsWon,
  ];
}
