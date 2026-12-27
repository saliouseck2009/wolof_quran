import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// Colours of the header of a question card.
enum QuizCardTone {
  /// A story: green gradient, Arabic name in gold.
  story,

  /// A revision: neutral brown gradient (« مراجعة »), never the prophet.
  revision,

  /// The question of the day: gold gradient, Arabic name in white.
  daily,
}

/// The question card: a gradient header with a label and a big Arabic
/// word, then the question on white.
class QuizStoryCard extends StatelessWidget {
  /// « RÉCIT DE MUSA · 2/4 », « RÉVISION ».
  final String label;

  /// موسى, مراجعة.
  final String arabic;

  final QuizCardTone tone;

  /// Below the header: the question, an optional label.
  final Widget child;

  const QuizStoryCard({
    super.key,
    required this.label,
    required this.arabic,
    required this.child,
    this.tone = QuizCardTone.story,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (start, end, arabicColor, relief) = switch (tone) {
      QuizCardTone.story => (c.greenHeader, c.greenDark, c.goldSoft, c.border),
      QuizCardTone.revision => (
        c.revisionHeader,
        c.revisionHeaderEnd,
        c.onFill,
        c.hintBorder,
      ),
      QuizCardTone.daily => (
        c.goldShadow,
        c.revisionHeader,
        c.onFill,
        c.hintBorder,
      ),
    };

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [BoxShadow(color: relief, offset: const Offset(0, 4))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 120),
            padding: const EdgeInsets.fromLTRB(14, 14, 24, 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [start, end],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    label.toUpperCase(),
                    style: QuizTextStyles.poppins(
                      size: 11,
                      weight: FontWeight.w700,
                      color: switch (tone) {
                        QuizCardTone.story => c.greenInk,
                        QuizCardTone.revision => c.onGold,
                        QuizCardTone.daily => c.goldStroke,
                      },
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  // Smaller rather than cut in two, on a small phone with
                  // large text.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      arabic,
                      maxLines: 1,
                      textDirection: TextDirection.rtl,
                      style: QuizTextStyles.arabic(
                        size: 54,
                        color: arabicColor,
                      ).copyWith(height: 1.25),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: child,
          ),
        ],
      ),
    );
  }
}
