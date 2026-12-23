import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';

/// The lives of a challenge: full hearts, then outlined ones.
class ChallengeHearts extends StatelessWidget {
  const ChallengeHearts({
    super.key,
    required this.left,
    required this.total,
    required this.texts,
    this.size = 26,
    this.raised = false,
  });

  final int left;
  final int total;
  final QuizTexts texts;
  final double size;

  /// The hearts in the middle are larger and higher (the start page).
  final bool raised;

  bool _isRaised(int i) => raised && total > 2 && i > 0 && i < total - 1;

  @override
  Widget build(BuildContext context) => Semantics(
    label: texts.of(QuizTextKeys.defiViesDescription, {
      'n': left,
      'total': total,
    }),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: raised
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.center,
      children: [
        for (var i = 0; i < total; i++)
          Padding(
            padding: EdgeInsets.fromLTRB(
              size * 0.1,
              0,
              size * 0.1,
              _isRaised(i) ? size * 0.25 : 0,
            ),
            child: Icon(
              i < left ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: QuizColors.of(context).heart,
              size: _isRaised(i) ? size * 1.3 : size,
            ),
          ),
      ],
    ),
  );
}

/// The red « -1 » next to the hearts after a mistake.
class LostLifeBadge extends StatelessWidget {
  /// Under a white text, readable in both themes.
  static const Color _red = Color(0xFFD5453A);

  const LostLifeBadge({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: _red,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '-1',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: QuizColors.of(context).onFill,
        ),
      ),
    ),
  );
}
