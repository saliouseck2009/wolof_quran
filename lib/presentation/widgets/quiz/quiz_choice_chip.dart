import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// One choice of a start page (mode, theme, number of questions).
class QuizChoiceChip extends StatelessWidget {
  const QuizChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? c.greenLight : c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? c.green : c.warmBorder,
              width: 2,
            ),
          ),
          child: Text(
            label,
            style: QuizTextStyles.poppins(
              size: 14,
              weight: FontWeight.w700,
              color: selected ? c.green : c.ink,
            ),
          ),
        ),
      ),
    );
  }
}
