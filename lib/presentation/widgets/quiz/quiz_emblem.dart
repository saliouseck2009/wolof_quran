import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// The illustration of a quiz page: an icon in a circle. Only objects and
/// symbols: the quiz never draws a living being.
class QuizEmblem extends StatelessWidget {
  final IconData icon;
  final double size;

  /// The circle, [QuizColors.halo] by default.
  final Color? background;

  /// The icon, [QuizColors.goldStroke] by default.
  final Color? foreground;

  const QuizEmblem({
    super.key,
    required this.icon,
    this.size = 56,
    this.background,
    this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? c.halo,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.5, color: foreground ?? c.goldStroke),
    );
  }
}

/// A short message of the quiz on a card (bilan, welcome, reminder offer),
/// with an optional [icon] before it.
class QuizMessageCard extends StatelessWidget {
  final String text;
  final IconData? icon;

  /// The card, [QuizColors.surface] by default.
  final Color? background;

  const QuizMessageCard({
    super.key,
    required this.text,
    this.icon,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background ?? c.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          if (icon case final icon?) ...[
            QuizEmblem(icon: icon, size: 44),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              text,
              style: QuizTextStyles.poppins(
                size: 14,
                color: c.ink,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
