import 'package:equatable/equatable.dart';

import '../../../../core/reading/local_date.dart';
import 'knowledge_key.dart';

/// The spaced revision of one piece of knowledge.
class ReviewCard extends Equatable {
  final KnowledgeKey key;

  /// Game the knowledge comes from (`recits`).
  final String game;

  /// 0-based index in the revision steps (0 = 1 day with the current
  /// rules).
  final int stepIndex;

  final LocalDate dueDate;
  final bool mastered;
  final LocalDate? masteredDate;

  /// Last variant shown or missed.
  final String? lastQuestionId;

  /// Day of the last mistake, for « Tu les avais manquées mardi ».
  final LocalDate? lastWrongDate;

  /// Number of mistakes.
  final int lapses;

  const ReviewCard({
    required this.key,
    required this.game,
    required this.stepIndex,
    required this.dueDate,
    this.mastered = false,
    this.masteredDate,
    this.lastQuestionId,
    this.lastWrongDate,
    this.lapses = 0,
  });

  /// Due [today]: not mastered and its day has come.
  bool isDue(LocalDate today) => !mastered && !dueDate.isAfter(today);

  ReviewCard copyWith({
    int? stepIndex,
    LocalDate? dueDate,
    bool? mastered,
    LocalDate? Function()? masteredDate,
    String? lastQuestionId,
    LocalDate? lastWrongDate,
    int? lapses,
  }) => ReviewCard(
    key: key,
    game: game,
    stepIndex: stepIndex ?? this.stepIndex,
    dueDate: dueDate ?? this.dueDate,
    mastered: mastered ?? this.mastered,
    masteredDate: masteredDate != null ? masteredDate() : this.masteredDate,
    lastQuestionId: lastQuestionId ?? this.lastQuestionId,
    lastWrongDate: lastWrongDate ?? this.lastWrongDate,
    lapses: lapses ?? this.lapses,
  );

  @override
  List<Object?> get props => [
    key,
    game,
    stepIndex,
    dueDate,
    mastered,
    masteredDate,
    lastQuestionId,
    lastWrongDate,
    lapses,
  ];
}
