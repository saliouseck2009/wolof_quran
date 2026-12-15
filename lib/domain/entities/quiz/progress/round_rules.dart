import 'dart:math';

import '../recits_catalog.dart';
import 'answer_outcome.dart';

/// Scoring and ordering rules of a game, all pure.
class RoundRules {
  const RoundRules._();

  /// Stars of a finished round, from the first attempt of each question:
  /// a mistake → 1, no mistake but a help → 2, all alone → 3.
  static int stars(Iterable<AnswerOutcome> firstAttempts) {
    if (firstAttempts.contains(AnswerOutcome.wrong)) return 1;
    if (firstAttempts.contains(AnswerOutcome.withHelp)) return 2;
    return 3;
  }

  /// Replaying keeps the best mark.
  static int bestStars(int? previousBest, int stars) =>
      previousBest == null ? stars : max(previousBest, stars);

  /// Round 1 is always open; round N opens once round N-1 has been
  /// finished, whatever its mark.
  static bool isUnlocked(int number, Set<int> finishedNumbers) =>
      number <= 1 || finishedNumbers.contains(number - 1);

  /// The « x2 », « 3 d'affilée » streak: right answers in a row, with or
  /// without help; a mistake resets it.
  static int nextStreak(int streak, AnswerOutcome outcome) =>
      outcome.isCorrect ? streak + 1 : 0;

  /// Where to insert the second attempt after a mistake at queue
  /// [position]: at least two other questions in between when there are,
  /// otherwise at the end.
  static int retryInsertIndex({
    required int position,
    required int queueLength,
  }) => min(position + 3, queueLength);

  /// A random display order of [count] choices: `order[i]` is the index,
  /// in the content, of the choice shown at place i.
  static List<int> shuffledOrder(int count, Random random) =>
      List<int>.generate(count, (i) => i)..shuffle(random);
}

/// The question shown for a story fact in a revision.
class RevisionVariant {
  final RecitQuestion question;

  /// True for a variant 2: « Formulée autrement ».
  final bool reformulated;

  const RevisionVariant(this.question, {required this.reformulated});

  /// The variant 2 when usable, labelled « Formulée autrement »; else the
  /// variant 1 (choices shuffled again by the caller), without the label;
  /// null when no variant is usable (withdrawals are already removed from
  /// [usableVariants]).
  static RevisionVariant? select(List<RecitQuestion> usableVariants) {
    RecitQuestion? first;
    for (final question in usableVariants) {
      if (question.variant >= 2) {
        return RevisionVariant(question, reformulated: true);
      }
      if (question.variant == 1) first ??= question;
    }
    return first == null ? null : RevisionVariant(first, reformulated: false);
  }
}
