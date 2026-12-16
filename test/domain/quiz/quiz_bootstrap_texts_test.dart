import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_bootstrap_texts.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_text_keys.dart';

void main() {
  test('the texts written in the code are those of textes-quiz.json', () {
    final source =
        (jsonDecode(
                  File('docs/quiz/textes/textes-quiz.json').readAsStringSync(),
                )
                as Map<String, dynamic>)['contenu']
            as Map<String, dynamic>;
    final keys = QuizTextKeys.all.where((k) => k.section == 'contenu');
    expect(
      keys.map((k) => k.key).toSet(),
      source.keys.where((k) => !k.startsWith('_')).toSet(),
    );
    for (final key in keys) {
      expect(
        quizBootstrapTexts.has('contenu', key.key),
        isTrue,
        reason: '$key',
      );
      expect(
        quizBootstrapTexts.get('contenu', key.key),
        source[key.key],
        reason: '$key',
      );
    }
  });
}
