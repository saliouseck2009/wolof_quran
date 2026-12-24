import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_effects.dart';
import 'quiz_text_styles.dart';

/// A small rounded label (« 2 à revoir », « Formulée autrement »).
class QuizPill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;
  final IconData? icon;
  final double fontSize;

  const QuizPill({
    super.key,
    required this.text,
    required this.background,
    required this.foreground,
    this.icon,
    this.fontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 3, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: QuizTextStyles.poppins(
                size: fontSize,
                weight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The « x2 » streak pill with its flame.
class QuizStreakPill extends StatelessWidget {
  final int streak;

  const QuizStreakPill({super.key, required this.streak});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return QuizHop(
      value: streak,
      child: QuizPill(
        text: 'x$streak',
        background: c.streakBackground,
        foreground: c.onStreak,
        icon: Icons.local_fire_department_rounded,
        fontSize: 14,
      ),
    );
  }
}
