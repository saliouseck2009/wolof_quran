import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'hudhud.dart';
import 'quiz_buttons.dart';
import 'quiz_text_styles.dart';

/// The panel under the answers after a reply: « Bravo ! » (green) or
/// « Presque ! » (coral), with the explanation, the verse reference and
/// « Continuer ».
class QuizResultPanel extends StatelessWidget {
  final bool success;

  /// « Bravo ! », « Presque ! ».
  final String title;

  /// « Trouvé seul · 3 d'affilée », « Bonne réponse : … ».
  final String subtitle;

  final String explanation;

  /// « Al Qasas · 28:8 ».
  final String reference;

  /// The « cette question revient demain » note of a mistake.
  final String? note;

  /// Bold start of [note] (« Jour validé quand même · 15 jours. »).
  final String? noteTitle;

  final String continueLabel;
  final VoidCallback onContinue;

  /// Icon before [subtitle] (the flame of « Jour validé »).
  final IconData? subtitleIcon;

  /// What Hudhud says, in a bubble (question of the day).
  final String? hudhudText;

  /// A text button under the main one (« Terminer »).
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  /// An icon before [continueLabel].
  final IconData? continueIcon;

  /// « Écouter l'explication en wolof », above the reference.
  final Widget? tafsir;

  /// The verses of the question, above the explanation.
  final Widget? verse;

  const QuizResultPanel({
    super.key,
    required this.success,
    required this.title,
    required this.subtitle,
    required this.explanation,
    required this.reference,
    required this.continueLabel,
    required this.onContinue,
    this.note,
    this.noteTitle,
    this.subtitleIcon,
    this.hudhudText,
    this.secondaryLabel,
    this.tafsir,
    this.verse,
    this.onSecondary,
    this.continueIcon,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final background = success ? c.successBackground : c.errorBackground;
    final accent = success ? c.success : c.error;
    final ink = success ? c.onSuccess : c.onError;
    final note = this.note;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      // At most three quarters of the screen; longer panels scroll.
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.75,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      success ? Icons.check_rounded : Icons.close_rounded,
                      color: c.surface,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: QuizTextStyles.poppins(
                            size: 24,
                            weight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        Row(
                          children: [
                            if (subtitleIcon != null) ...[
                              Icon(
                                subtitleIcon,
                                size: 16,
                                color: c.streakStroke,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Flexible(
                              child: Text(
                                subtitle,
                                style: QuizTextStyles.poppins(
                                  size: 14,
                                  weight: FontWeight.w600,
                                  color: ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (hudhudText != null) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Hudhud(size: 52),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                            bottomRight: Radius.circular(16),
                            bottomLeft: Radius.circular(4),
                          ),
                        ),
                        child: Text(
                          hudhudText!,
                          style: QuizTextStyles.poppins(
                            size: 14,
                            weight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (verse case final verse?) ...[
                const SizedBox(height: 14),
                verse,
              ],
              const SizedBox(height: 14),
              Text(
                explanation,
                style: QuizTextStyles.poppins(
                  size: 15,
                  color: c.ink,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              ?tafsir,
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.menu_book_outlined, size: 15, color: c.green),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        reference.toUpperCase(),
                        style: QuizTextStyles.poppins(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: c.green,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (note != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.history_rounded, color: c.goldDeep, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              if (noteTitle != null)
                                TextSpan(
                                  text: '$noteTitle ',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              TextSpan(text: note),
                            ],
                          ),
                          style: QuizTextStyles.poppins(
                            size: 13.5,
                            color: c.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              QuizPrimaryButton(
                label: continueLabel,
                icon: continueIcon,
                onPressed: onContinue,
                tone: success ? QuizButtonTone.success : QuizButtonTone.error,
              ),
              if (secondaryLabel != null) ...[
                const SizedBox(height: 6),
                Center(
                  child: QuizTextButton(
                    label: secondaryLabel!,
                    color: ink,
                    onPressed: onSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
