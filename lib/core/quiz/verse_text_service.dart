import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:quran/quran.dart' as quran;

/// Gives the texts of a verse shown by the quiz.
///
/// - Arabic: the `quran` package (same text as the verified source, only
///   the encoding differs), shown with the `Hafs` font.
/// - French: the `textes_fr` of the content pack (Hamidullah, Quran.ai
///   edition), never the translation of the `quran` package, which is
///   another edition. A missing French text is left out and logged.
class VerseTextService {
  final String? Function(int surah, int ayah) _frenchVerse;
  final void Function(int surah, int ayah) _onMissingFrench;

  /// [frenchVerse] usually is `RecitsCatalog.frenchVerse`.
  VerseTextService({
    required String? Function(int surah, int ayah) frenchVerse,
    void Function(int surah, int ayah)? onMissingFrench,
  }) : _frenchVerse = frenchVerse,
       _onMissingFrench = onMissingFrench ?? _logMissingFrench;

  String arabic(int surah, int ayah) => quran.getVerse(surah, ayah);

  /// Null when the pack has no French text for this verse.
  String? french(int surah, int ayah) {
    final text = _frenchVerse(surah, ayah);
    if (text == null) _onMissingFrench(surah, ayah);
    return text;
  }

  /// `Al Qasas · 28:9`, or `An Naml · 27:20-22` for a range. The surah
  /// name comes from the `quran` package, like the rest of the app.
  String reference(int surah, int ayah, [int? ayahEnd]) {
    final verses = ayahEnd == null || ayahEnd == ayah
        ? '$surah:$ayah'
        : '$surah:$ayah-$ayahEnd';
    return '${quran.getSurahName(surah)} · $verses';
  }

  /// Each verse from [ayah] to [ayahEnd] with its texts.
  List<QuizVerseText> verses(int surah, int ayah, [int? ayahEnd]) => [
    for (var current = ayah; current <= (ayahEnd ?? ayah); current++)
      QuizVerseText(
        surah: surah,
        ayah: current,
        arabic: arabic(surah, current),
        french: french(surah, current),
      ),
  ];

  static void _logMissingFrench(int surah, int ayah) {
    if (kDebugMode) log('VerseTextService: no French text for $surah:$ayah');
  }
}

/// One verse as the quiz shows it.
@immutable
class QuizVerseText {
  final int surah;
  final int ayah;
  final String arabic;

  /// Null when the content has no French text for this verse.
  final String? french;

  const QuizVerseText({
    required this.surah,
    required this.ayah,
    required this.arabic,
    required this.french,
  });
}
