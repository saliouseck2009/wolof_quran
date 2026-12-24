import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_bootstrap_texts.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_text_keys.dart';

void main() {
  Map<String, dynamic> read(String file) =>
      jsonDecode(File('docs/quiz/textes/$file').readAsStringSync())
          as Map<String, dynamic>;

  void expectSame(String language, Map<String, dynamic> source) {
    final texts = quizBootstrapTexts(language);
    final keys = QuizTextKeys.all.where((k) => k.section == 'contenu');
    expect(
      keys.map((k) => k.key).toSet(),
      source.keys.where((k) => !k.startsWith('_')).toSet(),
    );
    expect(texts.language, language);
    for (final key in keys) {
      expect(texts.has('contenu', key.key), isTrue, reason: '$key');
      expect(texts.get('contenu', key.key), source[key.key], reason: '$key');
    }
  }

  test('the texts written in the code are those of textes-quiz.json', () {
    expectSame('fr', read('textes-quiz.json')['contenu']);
  });

  test('and those of its English translation', () {
    expectSame('en', read('traductions/textes_en.json')['textes']['contenu']);
  });

  test('French for the other languages of the app', () {
    expect(quizBootstrapTexts('ar').language, 'fr');
  });
}
