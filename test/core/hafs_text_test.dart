import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/core/helpers/hafs_text.dart';

/// Each word with its signs « no vowel », « letter not pronounced » and « small
/// meem » (with the vowel before it), and the number of letters before each
/// one.
List<String> _signs(String text) => [
  for (final word
      in text
          .replaceAll(RegExp('[\u06D6-\u06DC\u06DE\u06E9\uFD3E\uFD3F]'), ' ')
          .split(RegExp(r'\s+')))
    if (RegExp('[\u0621-\u064A\u0671]').hasMatch(word)) _signsOf(word),
];

String _signsOf(String word) {
  final out = StringBuffer();
  var letters = 0;
  var before = 0;
  for (final rune in word.runes) {
    if (rune == 0x06E1 || rune == 0x0652 || rune == 0x06DF) {
      out.write('$letters:${rune.toRadixString(16)} ');
    } else if (rune == 0x06E2 || rune == 0x06ED) {
      final vowel = before >= 0x064B && before <= 0x0650 ? before : 0;
      out.write(
        '$letters:${vowel.toRadixString(16)}+${rune.toRadixString(16)} ',
      );
    } else if ((rune >= 0x0621 && rune <= 0x064A && rune != 0x0640) ||
        rune == 0x0671) {
      letters++;
    }
    before = rune;
  }
  return out.toString();
}

void main() {
  List<Map<String, dynamic>> read(String name) =>
      (jsonDecode(File('docs/quiz/rappels/$name').readAsStringSync()) as List)
          .cast<Map<String, dynamic>>();

  test('the sukun and the silent letter get the characters of the font', () {
    expect(hafsText('تَمِيلُوا\u06DF مَيْلًا'), 'تَمِيلُوا\u0652 مَي\u06E1لًا');
  });

  test('the small meem follows a single vowel', () {
    expect(hafsText('لَطِيف\u064C\u06E2'), 'لَطِيف\u064F\u06E2');
    expect(hafsText('نَفۡس\u064D\u06ED'), 'نَفۡس\u0650\u06ED');
    expect(hafsText('عَلِيم\u064B\u06E2ا'), 'عَلِيم\u064E\u06E2ا');
    expect(hafsText('عَظِيم\u064Bا'), 'عَظِيم\u064Bا');
  });

  test('every reminder and invocation is drawn with the signs of the Quran of '
      'the app', () {
    final cards = [
      for (final row in read('rappels_v2.json')) (row, row['ar'] as String),
      for (final row in read('duaas_v2.json'))
        (row, row['ar_verset'] as String),
    ];
    expect(cards, hasLength(greaterThan(500)));
    for (final (row, arabic) in cards) {
      final verses = [
        for (
          var v = row['verset_debut'] as int;
          v <= (row['verset_fin'] as int);
          v++
        )
          quran.getVerse(row['sourate'] as int, v),
      ].join(' ');
      expect(_signs(hafsText(arabic)), _signs(verses), reason: '${row['id']}');
    }
  });
}
