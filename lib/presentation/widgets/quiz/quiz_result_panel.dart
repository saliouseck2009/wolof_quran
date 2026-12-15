import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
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

  final String continueLabel;
  final VoidCallback onContinue;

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
      child: SafeArea(
        top: false,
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
                      Text(
                        subtitle,
                        style: QuizTextStyles.poppins(
                          size: 14,
                          weight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
            // TODO(A0): « Écouter le tafsir » chip once the audio
            // coordinator exists (phase 3).
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                      child: Text(
                        note,
                        style: QuizTextStyles.poppins(size: 13.5, color: c.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            QuizPrimaryButton(
              label: continueLabel,
              onPressed: onContinue,
              tone: success ? QuizButtonTone.success : QuizButtonTone.error,
            ),
          ],
        ),
      ),
    );
  }
}
