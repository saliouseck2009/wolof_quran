import 'package:equatable/equatable.dart';

import '../quiz_rules.dart';

/// The rules a game is scored with, frozen when it starts: a rule change
/// in the `regles` pack never changes a game already under way.
class ProgressRules extends Equatable {
  /// Revision steps in days, such as `[1, 3, 7, 21]`.
  final List<int> reviewStepsDays;

  /// 1-based step a card goes back to after a mistake.
  final int errorReturnStep;

  /// A right answer with help keeps the card on its step; when false it
  /// counts as a right answer alone.
  final bool hintKeepsStep;

  /// Star descriptions, kept for the record of the game.
  final Map<int, String> stars;

  const ProgressRules({
    required this.reviewStepsDays,
    required this.errorReturnStep,
    required this.hintKeepsStep,
    required this.stars,
  });

  factory ProgressRules.from(QuizRules rules) => ProgressRules(
    reviewStepsDays: rules.reviewStepsDays,
    errorReturnStep: rules.errorReturnStep,
    hintKeepsStep: rules.hintKeepsStep,
    stars: rules.stars,
  );

  static final ProgressRules defaults = ProgressRules.from(QuizRules.defaults);

  /// 0-based index of the step a card goes back to after a mistake.
  int get errorStepIndex =>
      (errorReturnStep - 1).clamp(0, reviewStepsDays.length - 1);

  int get lastStepIndex => reviewStepsDays.length - 1;

  Map<String, Object?> toJson() => {
    'review_steps_days': reviewStepsDays,
    'error_return_step': errorReturnStep,
    'hint_keeps_step': hintKeepsStep,
    'stars': {for (final e in stars.entries) '${e.key}': e.value},
  };

  /// Reads frozen rules; a missing value takes its default.
  factory ProgressRules.fromJson(Map<String, dynamic> json) {
    final fallback = ProgressRules.defaults;
    final steps = json['review_steps_days'];
    final stars = json['stars'];
    return ProgressRules(
      reviewStepsDays: steps is List && steps.isNotEmpty
          ? List.unmodifiable(steps.cast<int>())
          : fallback.reviewStepsDays,
      errorReturnStep:
          json['error_return_step'] as int? ?? fallback.errorReturnStep,
      hintKeepsStep: json['hint_keeps_step'] as bool? ?? fallback.hintKeepsStep,
      stars: stars is Map
          ? {for (final e in stars.entries) int.parse('${e.key}'): '${e.value}'}
          : fallback.stars,
    );
  }

  @override
  List<Object?> get props => [
    reviewStepsDays,
    errorReturnStep,
    hintKeepsStep,
    stars,
  ];
}
