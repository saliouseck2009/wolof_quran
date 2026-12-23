import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// States of an answer.
enum QuizAnswerState {
  /// Can be chosen.
  normal,

  /// Touched, waiting for the result.
  selected,

  /// The right answer, after answering.
  correct,

  /// The answer touched, when it is wrong.
  wrong,

  /// Taken away by « Retirer une réponse », or another answer after the
  /// result.
  removed,
}

/// An answer in relief with its letter (A, B, C).
class QuizAnswerButton extends StatelessWidget {
  final String letter;
  final String text;
  final QuizAnswerState state;

  /// Null when the answer cannot be touched (after the first touch, or
  /// removed).
  final VoidCallback? onTap;

  /// A verse in Arabic: right to left, in the Quran font.
  final bool arabic;

  /// Smaller text: a long verse among the answers.
  final bool compact;

  /// Under the text (« Sourate 78 »).
  final String? subtitle;

  /// At the end of the line: the Arabic name of a surah.
  final String? arabicName;

  const QuizAnswerButton({
    super.key,
    required this.letter,
    required this.text,
    this.state = QuizAnswerState.normal,
    this.onTap,
    this.arabic = false,
    this.compact = false,
    this.subtitle,
    this.arabicName,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (border, fill, letterFill, letterInk, textInk) = switch (state) {
      QuizAnswerState.normal => (
        c.border,
        c.surface,
        c.greenLight,
        c.green,
        c.ink,
      ),
      QuizAnswerState.selected => (
        c.green,
        c.greenLight,
        c.greenFill,
        c.onFill,
        c.ink,
      ),
      QuizAnswerState.correct => (
        c.success,
        c.successBackground,
        c.success.withValues(alpha: 0.55),
        c.onFill,
        c.ink.withValues(alpha: 0.6),
      ),
      QuizAnswerState.wrong => (
        c.error,
        c.errorBackground,
        c.error.withValues(alpha: 0.55),
        c.onFill,
        c.ink.withValues(alpha: 0.6),
      ),
      QuizAnswerState.removed => (
        c.border.withValues(alpha: 0.6),
        c.surface.withValues(alpha: 0.6),
        c.disabled,
        c.onDisabled,
        c.onDisabled,
      ),
    };
    final removed = state == QuizAnswerState.removed;

    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: state == QuizAnswerState.selected,
      label: subtitle == null ? '$letter. $text' : '$letter. $text, $subtitle',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border, width: 2),
            boxShadow: [BoxShadow(color: border, offset: const Offset(0, 4))],
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: letterFill,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  letter,
                  // A mark, not a text to read: it stays in its square.
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.3),
                  style: QuizTextStyles.poppins(
                    weight: FontWeight.w700,
                    color: letterInk,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _withArabicName(
                  Column(
                    crossAxisAlignment: arabic
                        ? CrossAxisAlignment.stretch
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        arabic ? text : frenchSpaces(text),
                        textDirection: arabic ? TextDirection.rtl : null,
                        textAlign: arabic ? TextAlign.right : null,
                        style: arabic
                            ? QuizTextStyles.arabic(size: 23, color: textInk)
                            : QuizTextStyles.poppins(
                                size: compact ? 14 : 16,
                                weight: FontWeight.w600,
                                color: textInk,
                                decoration: removed
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                      ),
                      if (subtitle case final subtitle?)
                        Text(
                          subtitle,
                          style: QuizTextStyles.poppins(
                            size: 12.5,
                            color: removed ? textInk : c.inkSecondary,
                          ),
                        ),
                    ],
                  ),
                  textInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The Arabic name at the end of the line, or on a line of its own when
  /// a large font leaves no room.
  Widget _withArabicName(Widget label, Color ink) {
    final name = arabicName;
    if (name == null) return label;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      children: [
        label,
        Text(
          name,
          textDirection: TextDirection.rtl,
          style: QuizTextStyles.arabic(size: 22, color: ink),
        ),
      ],
    );
  }
}
