import '../../../../core/reading/local_date.dart';
import 'answer_outcome.dart';
import 'knowledge_key.dart';
import 'progress_rules.dart';
import 'review_card.dart';

/// Where an answer was given.
enum AnswerContext {
  /// A round, the question of the day… : only mistakes create cards.
  play,

  /// A revision question, first attempt.
  revision,

  /// The second attempt after a mistake in a revision: recorded, but it
  /// never changes the card.
  revisionRetry,
}

/// The spaced revision rules (brief, section 6). Pure: due dates are
/// calendar days, never durations.
class ReviewScheduler {
  final ProgressRules rules;

  const ReviewScheduler(this.rules);

  /// The card after an answer, or null when the card does not change.
  ReviewCard? apply({
    required ReviewCard? card,
    required KnowledgeKey key,
    required String questionId,
    required AnswerOutcome outcome,
    required AnswerContext context,
    required LocalDate today,
  }) {
    if (context == AnswerContext.revisionRetry) return null;

    if (outcome == AnswerOutcome.wrong) {
      // New card, or back to the error step: never a duplicate.
      final step = rules.errorStepIndex;
      final due = today.addDays(rules.reviewStepsDays[step]);
      return card == null
          ? ReviewCard(
              key: key,
              game: key.game,
              stepIndex: step,
              dueDate: due,
              lastQuestionId: questionId,
              lastWrongDate: today,
              lapses: 1,
            )
          : card.copyWith(
              stepIndex: step,
              dueDate: due,
              mastered: false,
              masteredDate: () => null,
              lastQuestionId: questionId,
              lastWrongDate: today,
              lapses: card.lapses + 1,
            );
    }

    // A right answer only moves a card during a revision.
    if (context != AnswerContext.revision || card == null) return null;

    final current = card.stepIndex.clamp(0, rules.lastStepIndex);
    final keepsStep = outcome == AnswerOutcome.withHelp && rules.hintKeepsStep;
    if (keepsStep) {
      return card.copyWith(
        stepIndex: current,
        dueDate: today.addDays(rules.reviewStepsDays[current]),
        lastQuestionId: questionId,
      );
    }
    if (current >= rules.lastStepIndex) {
      return card.copyWith(
        stepIndex: current,
        mastered: true,
        masteredDate: () => today,
        lastQuestionId: questionId,
      );
    }
    final next = current + 1;
    return card.copyWith(
      stepIndex: next,
      dueDate: today.addDays(rules.reviewStepsDays[next]),
      lastQuestionId: questionId,
    );
  }
}
