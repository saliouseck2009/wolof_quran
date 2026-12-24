import 'package:flutter/material.dart';

import '../../../core/navigation/quiz_page_route.dart';
import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// The corners of a card, as on the cards of the rest of the app.
const double quizCardRadius = 20;

/// A card of the quiz, drawn like the cards of the rest of the app: a plain
/// surface with no outline.
///
/// An outline is kept for what it tells: the choice made, a right or wrong
/// answer, a medal won. Never outline a card only to set it apart from the
/// background.
BoxDecoration quizCardDecoration(QuizColors c) => BoxDecoration(
  color: c.surface,
  borderRadius: BorderRadius.circular(quizCardRadius),
);

/// One of several choices: only the one made is outlined. The outline is
/// always there, transparent, so that choosing moves nothing.
///
/// [onCard]: on a white card or sheet, the others are cream to stay visible.
BoxDecoration quizChoiceDecoration(
  QuizColors c, {
  required bool selected,
  double radius = 14,
  bool onCard = false,
}) => BoxDecoration(
  color: selected
      ? c.greenLight
      : onCard
      ? c.background
      : c.surface,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: selected ? c.green : Colors.transparent, width: 2),
);

/// A card that opens something, with the ripple of the rest of the app.
class QuizCard extends StatelessWidget {
  const QuizCard({
    super.key,
    required this.child,
    required this.onTap,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final radius = BorderRadius.circular(quizCardRadius);
    return Semantics(
      button: true,
      child: Material(
        color: c.surface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => QuizPageRoute.openFrom(context, onTap),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// A card that opens a game: its icon, its name and a line about it.
class QuizGameCard extends StatelessWidget {
  const QuizGameCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return QuizCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: c.green, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: QuizTextStyles.poppins(
                    weight: FontWeight.w700,
                    color: c.green,
                  ),
                ),
                Text(
                  subtitle,
                  style: QuizTextStyles.poppins(
                    size: 12.5,
                    color: c.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: c.inkSecondary),
        ],
      ),
    );
  }
}
