import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';

/// The lives of a challenge: full hearts, then outlined ones.
class ChallengeHearts extends StatelessWidget {
  static const Color red = Color(0xFFD5453A);

  const ChallengeHearts({
    super.key,
    required this.left,
    required this.total,
    required this.texts,
    this.size = 26,
  });

  final int left;
  final int total;
  final QuizTexts texts;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: texts.of(QuizTextKeys.defiViesDescription, {
      'n': left,
      'total': total,
    }),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: size * 0.1),
            child: Icon(
              i < left ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: red,
              size: size,
            ),
          ),
      ],
    ),
  );
}

/// The red « -1 » next to the hearts after a mistake.
class LostLifeBadge extends StatelessWidget {
  const LostLifeBadge({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: ChallengeHearts.red,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '-1',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: QuizColors.of(context).surface,
        ),
      ),
    ),
  );
}
