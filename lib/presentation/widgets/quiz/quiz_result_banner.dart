import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_effects.dart';
import 'quiz_text_styles.dart';

/// Right or wrong, at the top of a result that shows verses.
class QuizResultBanner extends StatelessWidget {
  const QuizResultBanner({
    super.key,
    required this.right,
    required this.title,
    required this.text,
  });

  final bool right;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final ink = right ? c.onSuccess : c.onError;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: right ? c.successBackground : c.errorBackground,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: right ? c.success : c.error,
            child: QuizDrawnMark(right: right, color: c.onFill, size: 27),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QuizPop(
                  child: Text(
                    title,
                    style: QuizTextStyles.poppins(
                      size: 20,
                      weight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                ),
                Text(
                  text,
                  style: QuizTextStyles.poppins(
                    size: 13.5,
                    weight: FontWeight.w600,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
