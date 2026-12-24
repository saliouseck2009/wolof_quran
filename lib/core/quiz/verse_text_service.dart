import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:quran/quran.dart' as quran;

/// Gives the texts of a verse shown by the quiz.
///
/// - Arabic: the `quran` package (same text as the verified source, only
///   the encoding differs), shown with the `Hafs` font.
/// - Translation, in the language of the quiz. In French, the `textes_fr`
///   of the content pack (Hamidullah, Quran.ai edition), never the one of
///   the `quran` package, which is another edition; in English, Saheeh
///   International. A missing translation is left out and logged.
class VerseTextService {
  final String? Function(int surah, int ayah) _translation;
  final void Function(int surah, int ayah) _onMissing;

  /// [translation] usually is `RecitsCatalog.translation`.
  VerseTextService({
    required String? Function(int surah, int ayah) translation,
    void Function(int surah, int ayah)? onMissing,
  }) : _translation = translation,
       _onMissing = onMissing ?? _logMissing;

  String arabic(int surah, int ayah) => quran.getVerse(surah, ayah);

  /// Null when the content has no translation of this verse.
  String? translation(int surah, int ayah) {
    final text = _translation(surah, ayah);
    if (text == null) _onMissing(surah, ayah);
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
        translation: translation(surah, current),
      ),
  ];

  static void _logMissing(int surah, int ayah) {
    if (kDebugMode) log('VerseTextService: no translation of $surah:$ayah');
  }
}

/// One verse as the quiz shows it.
@immutable
class QuizVerseText {
  final int surah;
  final int ayah;
  final String arabic;

  /// Null when the content has no translation of this verse.
  final String? translation;

  const QuizVerseText({
    required this.surah,
    required this.ayah,
    required this.arabic,
    required this.translation,
  });
}
