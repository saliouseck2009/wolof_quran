import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

class SurahBasmalaWidget extends StatelessWidget {
  const SurahBasmalaWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          // Not `quran.basmala`: its sukun is not the one of the font.
          quran.getVerse(1, 1),
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: 'Hafs',
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: isDark ? colorScheme.onPrimary : colorScheme.primary,
            height: 1.8,
          ),
        ),
      ),
    );
  }
}
