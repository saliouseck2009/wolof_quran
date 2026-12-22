import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// Verses of the Quran set apart from the text around them: a cream page,
/// the font of the mushaf, and the end-of-verse sign after each verse.
/// Never the verse number, which may help to guess.
class QuizVerseBox extends StatelessWidget {
  const QuizVerseBox({
    super.key,
    required this.label,
    required this.surah,
    required this.startAyah,
    required this.endAyah,
    this.fontSize = 26,
  });

  /// « LE VERSET ».
  final String label;
  final int surah;
  final int startAyah;
  final int endAyah;
  final double fontSize;

  static const _endOfVerse = '\u06DD';

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: c.hintBackground,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.menu_book_rounded, size: 15, color: c.onGold),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: QuizTextStyles.poppins(
                    size: 11.5,
                    weight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: c.onGold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text.rich(
            TextSpan(
              children: [
                for (var ayah = startAyah; ayah <= endAyah; ayah++) ...[
                  TextSpan(text: quran.getVerse(surah, ayah)),
                  TextSpan(
                    // Never alone on its line.
                    text: '\u00A0$_endOfVerse ',
                    style: TextStyle(color: c.goldStroke),
                  ),
                ],
              ],
            ),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: QuizTextStyles.arabic(
              size: fontSize,
              color: c.ink,
            ).copyWith(height: 1.9),
          ),
        ],
      ),
    );
  }
}
