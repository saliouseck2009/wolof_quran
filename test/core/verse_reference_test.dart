import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/core/helpers/verse_reference.dart';

void main() {
  VerseReference? parse(String query) => VerseReference.parse(query);
  VerseReference ref(int surah, [int? verse]) =>
      VerseReference(surahNumber: surah, verseNumber: verse);

  group('numbers', () {
    test('reads surah and verse with any separator', () {
      for (final query in [
        '2:255',
        '2.255',
        '2 255',
        '2/255',
        '2-255',
        ' 2 : 255 ',
      ]) {
        expect(parse(query), ref(2, 255), reason: query);
      }
    });

    test('reads a bare number as a surah', () {
      expect(parse('36'), ref(36));
      expect(parse('114'), ref(114));
    });

    test('reads Arabic digits', () {
      expect(parse('٢:٢٥٥'), ref(2, 255));
    });

    test('rejects surahs out of range', () {
      expect(parse('0'), isNull);
      expect(parse('115'), isNull);
      expect(parse('255'), isNull);
    });

    test('keeps the surah when the verse does not exist', () {
      expect(parse('1:8'), ref(1));
      expect(parse('2:0'), ref(2));
    });
  });

  group('names', () {
    test('finds the surah with or without the article', () {
      expect(parse('Al Baqarah'), ref(2));
      expect(parse('al-baqara'), ref(2));
      expect(parse('baqara'), ref(2));
      expect(parse('Ikhlas'), ref(112));
      expect(parse('yasin'), ref(36));
    });

    test('reads a verse after the name', () {
      expect(parse('baqara 255'), ref(2, 255));
      expect(parse('Al-Baqarah:255'), ref(2, 255));
      expect(parse('kahf 10'), ref(18, 10));
    });

    test('finds French, English and Arabic names', () {
      expect(parse('la vache 255'), ref(2, 255));
      expect(parse('vache'), ref(2));
      expect(parse('The Cow'), ref(2));
      expect(parse('البقرة ٢٥٥'), ref(2, 255));
      expect(parse('الكهف'), ref(18));
    });

    test('prefers a whole name to the start of a longer one', () {
      expect(parse('nas'), ref(114));
      expect(parse('nasr'), ref(110));
    });

    test('uses the translation names it is given', () {
      expect(
        VerseReference.parse(
          'araignee 41',
          translationName: quran.getSurahNameFrench,
        ),
        ref(29, 41),
      );
    });

    test('gives up when two surahs share the name', () {
      // The quran package names both 1 and 94 "L'ouverture" in French.
      expect(parse('ouverture'), isNull);
    });

    test('ignores short or ambiguous words', () {
      expect(parse('al'), isNull);
      expect(parse('dieu'), isNull);
      expect(parse('misericorde'), isNull);
    });
  });
}
