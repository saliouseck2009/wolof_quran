/// Double vowels written before the small meem, and the single vowel the font
/// expects there.
const _beforeSmallMeem = {
  '\u064B': '\u064E',
  '\u064C': '\u064F',
  '\u064D': '\u0650',
};

final _doubleVowelAndMeem = RegExp('[\u064B-\u064D](?=[\u06E2\u06ED])');

/// The Arabic of the reminders and invocations as the `Hafs` font expects it.
///
/// Their text (quran.com) and the Quran of the app (package `quran`) do not
/// write three signs with the same characters:
///
/// | sign                       | reminders      | `Hafs` font    |
/// | -------------------------- | -------------- | -------------- |
/// | sukun                      | U+0652         | U+06E1         |
/// | letter not pronounced      | U+06DF         | U+0652         |
/// | double vowel, small meem   | double, meem   | single, meem   |
///
/// Without this, the font draws a big dot for the silent letter, the mark of
/// a silent letter for every sukun, and two signs on top of each other. For
/// the display only: the stored text is never changed.
String hafsText(String text) => text
    .replaceAll('\u0652', '\u06E1')
    .replaceAll('\u06DF', '\u0652')
    .replaceAllMapped(
      _doubleVowelAndMeem,
      (match) => _beforeSmallMeem[match[0]]!,
    );
