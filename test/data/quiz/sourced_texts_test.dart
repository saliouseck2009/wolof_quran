// The Quran and its published translations are never changed, not even for an
// obvious typo: what the content quotes is copied letter for letter. In French
// the source is the translation of the reader (package `quran`), so a verse
// reads the same in the quiz, in the reminders and in the surah pages.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran/translations/en_saheeh.dart';
import 'package:quran/translations/fr_hamidullah.dart';

const _root = 'docs/quiz';
const _hamidullah = '$_root/textes/hamidullah-fr-app.json';

dynamic _read(String path) => jsonDecode(File(path).readAsStringSync());

String _oneSpace(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

void main() {
  final french = (_read(_hamidullah)['versets'] as Map).cast<String, String>();
  final english = {
    for (final verse in enSaheeh.cast<Map>())
      '${verse['surah_number']}:${verse['verse_number']}':
          verse['content'] as String,
  };

  String passage(Map card, Map<String, String> verses) => [
    for (var a = card['verset_debut'] as int; a <= card['verset_fin']; a++)
      verses['${card['sourate']}:$a']!,
  ].join(' ');

  test('the French translation is the one of the reader', () {
    expect(french, {
      for (final verse in frHamidullah.cast<Map>())
        '${verse['surah_number']}:${verse['verse_number']}': verse['content'],
    });
    expect(french, hasLength(6236));
  });

  test('the reminders and the supplications show the verses unchanged', () {
    for (final (file, field) in [
      ('rappels_v2.json', 'fr'),
      ('duaas_v2.json', 'fr_verset'),
    ]) {
      for (final card in (_read('$_root/rappels/$file') as List).cast<Map>()) {
        expect(
          _oneSpace(card[field] as String),
          _oneSpace(passage(card, french)),
          reason: '${card['id']}',
        );
      }
    }
  });

  test('a supplication taken out of a verse keeps its exact words', () {
    final translated =
        _read('$_root/rappels/traductions/invocations_en.json')['invocations']
            as Map;
    for (final card
        in (_read('$_root/rappels/duaas_v2.json') as List).cast<Map>()) {
      final id = card['id'];
      expect(
        _oneSpace(card['fr_verset'] as String),
        contains(_oneSpace(card['fr_invocation'] as String)),
        reason: '$id, French',
      );
      expect(
        _oneSpace(card['ar_verset'] as String),
        contains(_oneSpace(card['ar_invocation'] as String)),
        reason: '$id, Arabic',
      );
      if (translated[id]['invocation'] case final String part) {
        expect(passage(card, english), contains(part), reason: '$id, English');
      }
    }
  });

  test('a sentence quoted by a story is copied from its translation', () {
    final quotation = RegExp('«\\s*([^«»]+?)\\s*»|“([^“”]+?)”');
    final translated =
        _read('$_root/variantes/traductions/recits_en.json')['questions']
            as Map;
    // Our own sentences are typed with curly apostrophes, the package is not.
    String straight(String text) => text.replaceAll('’', "'");
    void check(String id, Map<String, String> verses, Iterable<String> texts) {
      final source = straight(verses.values.join('\n'));
      for (final text in texts) {
        for (final match in quotation.allMatches(text)) {
          // The full stop belongs to the sentence that quotes.
          final quoted = (match[1] ?? match[2]!).replaceFirst(
            RegExp(r'[.,;:!?]\s*$'),
            '',
          );
          if (quoted.split(RegExp(r'\s+')).length < 6) continue;
          expect(source, contains(straight(quoted)), reason: id);
        }
      }
    }

    for (final question
        in (_read('$_root/variantes/questions-personnages_v6.json') as List)
            .cast<Map>()) {
      final id = question['id'] as String;
      check(id, french, [
        question['question']['fr'] as String,
        question['explication']['fr'] as String,
        for (final choice in question['choix'] as List) choice['fr'] as String,
      ]);
      final other = translated[id] as Map;
      check(id, english, [
        other['question'] as String,
        other['explication'] as String,
        ...(other['choix'] as List).cast<String>(),
      ]);
    }
  });
}
