import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// The revision steps (1 j, 3 j, 7 j, 21 j): steps passed are checked,
/// the current one is gold, those to come are empty.
class ReviewStepsTrack extends StatelessWidget {
  /// Labels of the steps, such as « 1 j ».
  final List<String> labels;

  /// 0-based current step, or null to show the steps alone.
  final int? current;

  /// Every step passed.
  final bool mastered;

  const ReviewStepsTrack({
    super.key,
    required this.labels,
    this.current,
    this.mastered = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    Widget dot(int i) {
      final passed = mastered || (current != null && i < current!);
      final isCurrent = !mastered && current == i;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            key: ValueKey(
              'step-$i-${passed
                  ? 'passed'
                  : isCurrent
                  ? 'current'
                  : 'next'}',
            ),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: passed
                  ? c.revisionHeader
                  : isCurrent
                  ? c.gold
                  : c.surface,
              border: Border.all(
                color: passed
                    ? c.revisionHeader
                    : isCurrent
                    ? c.goldStroke
                    : c.warmBorder,
                width: 2,
              ),
            ),
            child: passed
                ? Icon(Icons.check_rounded, size: 18, color: c.surface)
                : null,
          ),
          const SizedBox(height: 6),
          Text(
            labels[i],
            style: QuizTextStyles.poppins(
              size: 12,
              weight: FontWeight.w700,
              color: c.onGold,
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 15),
                child: Container(
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  color: mastered || (current != null && i <= current!)
                      ? c.revisionHeader
                      : c.warmBorder,
                ),
              ),
            ),
          dot(i),
        ],
      ],
    );
  }
}
