import 'package:quran/quran.dart' as quran;

/// A surah, and optionally a verse in it, read from what the user typed in a
/// search field: "2:255", "2 255", "baqara 255", "البقرة ٢٥٥", "la vache".
class VerseReference {
  const VerseReference({required this.surahNumber, this.verseNumber});

  final int surahNumber;

  /// Null when only a surah was typed.
  final int? verseNumber;

  static final RegExp _numbers = RegExp(
    r'^(\d{1,3})(?:\s*[:.,/\-\s]\s*(\d{1,3}))?$',
  );
  static final RegExp _nameThenVerse = RegExp(
    r'^(.*?\D)\s*[:.,/\-]?\s*(\d{1,3})$',
  );

  /// Words dropped from the start of surah names so that "baqara" finds
  /// "Al Baqarah" and "vache" finds "La Vache".
  static const Set<String> _articles = {
    'al',
    'an',
    'ar',
    'as',
    'at',
    'ad',
    'adh',
    'ash',
    'az',
    'aal',
    'el',
    'la',
    'le',
    'les',
    'l',
    'the',
    'ال',
  };

  /// Reads [query] as a reference, or returns null when it does not look like
  /// one. [translationName] gives the surah name in the reading translation
  /// (French names for the French translation, for instance).
  ///
  /// A bare number is read as a surah number. A name alone needs at least
  /// three letters, so ordinary words searched in the translation are not
  /// taken for surah names too eagerly.
  static VerseReference? parse(
    String query, {
    String Function(int surahNumber)? translationName,
  }) {
    final text = _westernDigits(query.trim());
    if (text.isEmpty) return null;

    final numbers = _numbers.firstMatch(text);
    if (numbers != null) {
      final surah = int.parse(numbers.group(1)!);
      if (surah < 1 || surah > quran.totalSurahCount) return null;
      return VerseReference(
        surahNumber: surah,
        verseNumber: _verseIn(surah, numbers.group(2)),
      );
    }

    var name = text;
    String? verse;
    final withVerse = _nameThenVerse.firstMatch(text);
    if (withVerse != null) {
      name = withVerse.group(1)!;
      verse = withVerse.group(2);
    }

    final surah = matchSurahName(name, translationName: translationName);
    if (surah == null) return null;
    return VerseReference(
      surahNumber: surah,
      verseNumber: _verseIn(surah, verse),
    );
  }

  /// The surah whose name best matches [name], or null when none does or
  /// when several match equally well.
  static int? matchSurahName(
    String name, {
    String Function(int surahNumber)? translationName,
  }) {
    final query = _normalize(name);
    if (query.length < 3) return null;

    var bestScore = 0;
    final best = <int>[];
    for (var surah = 1; surah <= quran.totalSurahCount; surah++) {
      final score = _score(query, _namesOf(surah, translationName));
      if (score == 0 || score < bestScore) continue;
      if (score > bestScore) {
        bestScore = score;
        best.clear();
      }
      best.add(surah);
    }
    return best.length == 1 ? best.single : null;
  }

  static int? _verseIn(int surah, String? digits) {
    if (digits == null) return null;
    final verse = int.parse(digits);
    if (verse < 1 || verse > quran.getVerseCount(surah)) return null;
    return verse;
  }

  static Iterable<String> _namesOf(
    int surah,
    String Function(int surahNumber)? translationName,
  ) sync* {
    final names = [
      quran.getSurahName(surah),
      quran.getSurahNameEnglish(surah),
      quran.getSurahNameFrench(surah),
      quran.getSurahNameArabic(surah),
      if (translationName != null) translationName(surah),
    ];
    for (final name in names) {
      yield _normalize(name);
      final words = name.trim().split(RegExp(r"[\s'’\-]+"));
      if (words.length > 1 && _articles.contains(words.first.toLowerCase())) {
        yield _normalize(words.skip(1).join(' '));
      }
      // The Arabic article is written attached: البقرة.
      if (name.startsWith('ال') && name.length > 3) {
        yield _normalize(name.substring(2));
      }
    }
  }

  /// 2 for a whole name, 1 for the start of a name. A word in the middle of a
  /// name does not count: "misericorde" would otherwise find Ar-Rahman.
  static int _score(String query, Iterable<String> names) {
    var score = 0;
    for (final name in names) {
      if (name.isEmpty) continue;
      if (name == query) return 2;
      if (name.startsWith(query)) score = 1;
    }
    return score;
  }

  static const Map<String, String> _latinFolds = {
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'á': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'í': 'i',
    'ô': 'o',
    'ö': 'o',
    'ó': 'o',
    'û': 'u',
    'ü': 'u',
    'ù': 'u',
    'ú': 'u',
    'ç': 'c',
    'ı': 'i',
    'ş': 's',
    'ğ': 'g',
  };

  static const Map<String, String> _arabicFolds = {
    'أ': 'ا',
    'إ': 'ا',
    'آ': 'ا',
    'ٱ': 'ا',
    'ة': 'ه',
    'ى': 'ي',
  };

  /// Lower case, no accents, Arabic diacritics or punctuation, and repeated
  /// letters collapsed, so "Al Ikhlaas", "al-ikhlas" and "ikhlass" compare
  /// equal once the article is gone.
  static String _normalize(String value) {
    final buffer = StringBuffer();
    String? previous;
    for (final rune in value.toLowerCase().runes) {
      var char = String.fromCharCode(rune);
      // Arabic harakat, tanwin, shadda, sukun, dagger alif and tatweel.
      if ((rune >= 0x064B && rune <= 0x065F) ||
          rune == 0x0670 ||
          rune == 0x0640) {
        continue;
      }
      char = _latinFolds[char] ?? _arabicFolds[char] ?? char;
      if (!RegExp(r'[a-z0-9ء-ي]').hasMatch(char)) continue;
      if (char == previous) continue;
      buffer.write(char);
      previous = char;
    }
    // A final "h" is often dropped: "Baqara" for "Al Baqarah".
    var result = buffer.toString();
    if (result.length > 3 && result.endsWith('ah')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  static String _westernDigits(String value) {
    final buffer = StringBuffer();
    for (final rune in value.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(0x30 + rune - 0x0660);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(0x30 + rune - 0x06F0);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  @override
  bool operator ==(Object other) =>
      other is VerseReference &&
      other.surahNumber == surahNumber &&
      other.verseNumber == verseNumber;

  @override
  int get hashCode => Object.hash(surahNumber, verseNumber);

  @override
  String toString() => verseNumber == null
      ? 'VerseReference($surahNumber)'
      : 'VerseReference($surahNumber:$verseNumber)';
}
