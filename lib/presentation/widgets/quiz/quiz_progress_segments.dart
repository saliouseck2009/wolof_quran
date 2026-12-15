import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';

/// One segment per question: coloured by its outcome once answered, gold
/// for the current one, grey for those to come.
class QuizProgressSegments extends StatelessWidget {
  /// Outcome of each answered question, in order.
  final List<AnswerOutcome> outcomes;

  final int total;

  const QuizProgressSegments({
    super.key,
    required this.outcomes,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    Color colorAt(int i) {
      if (i < outcomes.length) {
        return switch (outcomes[i]) {
          AnswerOutcome.alone => c.success,
          AnswerOutcome.withHelp => c.goldDeep,
          AnswerOutcome.wrong => c.error,
        };
      }
      return i == outcomes.length ? c.gold : c.track;
    }

    return Semantics(
      label: '${outcomes.length} / $total',
      child: Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Container(
                key: ValueKey('segment-$i'),
                height: 10,
                decoration: BoxDecoration(
                  color: colorAt(i),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
