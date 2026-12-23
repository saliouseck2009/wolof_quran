import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import 'quiz_text_styles.dart';

/// The progress of a game: one dot per question, with its outcome once
/// answered, and the number of the question on screen in a gold ring.
///
/// Ten dots at most: a longer game goes on ten by ten, with « 12 / 20 »
/// beside them.
class QuizStepper extends StatelessWidget {
  /// Outcome of each question, null when not answered yet.
  final List<AnswerOutcome?> outcomes;

  /// 1-based number of the question on screen.
  final int current;

  const QuizStepper({super.key, required this.outcomes, required this.current});

  static const int pageSize = 10;
  static const double _maxDot = 24;

  int get total => outcomes.length;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    if (total == 0) return const SizedBox.shrink();
    final index = (current - 1).clamp(0, total - 1);
    final first = index ~/ pageSize * pageSize;
    final last = math.min(first + pageSize, total);
    return Semantics(
      container: true,
      label: '${index + 1} / $total',
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // The size a full page of dots needs, so that the dots of
                // the last page do not grow.
                final slots = math.min(total, pageSize);
                final slot = math.min(constraints.maxWidth / slots, 34.0);
                final dot = math.min(slot - 3, _maxDot);
                return Row(
                  children: [
                    for (var i = first; i < last; i++)
                      SizedBox(
                        width: slot,
                        child: Center(
                          child: _Dot(
                            key: ValueKey('step-$i'),
                            size: dot,
                            number: i + 1,
                            outcome: outcomes[i],
                            isCurrent: i == index,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          if (total > pageSize) ...[
            const SizedBox(width: 6),
            Text(
              '${index + 1} / $total',
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.3),
              style: QuizTextStyles.poppins(
                size: 13,
                weight: FontWeight.w700,
                color: c.inkSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final double size;
  final int number;
  final AnswerOutcome? outcome;
  final bool isCurrent;

  const _Dot({
    super.key,
    required this.size,
    required this.number,
    required this.outcome,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final outcome = this.outcome;
    final waiting = isCurrent && outcome == null;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: switch (outcome) {
          AnswerOutcome.alone => c.success,
          AnswerOutcome.withHelp => c.goldDeep,
          AnswerOutcome.wrong => c.error,
          null => isCurrent ? c.surface : c.track,
        },
        border: waiting ? Border.all(color: c.gold, width: size * 0.13) : null,
      ),
      child: outcome != null
          ? Icon(
              outcome.isCorrect ? Icons.check_rounded : Icons.close_rounded,
              size: size * 0.68,
              color: c.onFill,
            )
          : waiting
          ? FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$number',
                textScaler: TextScaler.noScaling,
                style: QuizTextStyles.poppins(
                  size: size * 0.52,
                  weight: FontWeight.w800,
                  height: 1,
                  color: c.brownInk,
                ),
              ),
            )
          : null,
    );
  }
}
