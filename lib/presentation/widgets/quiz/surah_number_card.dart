import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';
import 'quiz_verse_card.dart';

/// A surah with its number: « 67 · Al-Mulk · La royauté · الملك ».
class SurahNumberCard extends StatelessWidget {
  const SurahNumberCard({
    super.key,
    required this.surah,
    required this.name,
    this.meaning,
    this.tone = QuizVerseTone.plain,
    this.badge,
  });

  final int surah;
  final String name;
  final String? meaning;
  final QuizVerseTone tone;

  /// « BONNE RÉPONSE », « TON CHOIX ».
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final color = switch (tone) {
      QuizVerseTone.plain => c.greenFill,
      QuizVerseTone.right => c.success,
      QuizVerseTone.wrong => c.error,
    };
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: quizVerseDecoration(c, tone),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(14),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$surah',
                  style: QuizTextStyles.poppins(
                    size: 21,
                    weight: FontWeight.w800,
                    color: c.onFill,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (badge case final badge?)
                    Text(
                      badge,
                      style: QuizTextStyles.poppins(
                        size: 11,
                        weight: FontWeight.w700,
                        color: tone == QuizVerseTone.right
                            ? c.onSuccess
                            : c.onError,
                      ),
                    ),
                  Text(
                    name,
                    style: QuizTextStyles.poppins(
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  if (meaning case final meaning?)
                    Text(
                      meaning,
                      style: QuizTextStyles.poppins(
                        size: 13,
                        color: c.inkSecondary,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  quran.getSurahNameArabic(surah),
                  textDirection: TextDirection.rtl,
                  style: QuizTextStyles.arabic(size: 26, color: c.ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
