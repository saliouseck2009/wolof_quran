import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_text_keys.dart';

/// Every text key the code uses must exist in the source of the `textes`
/// pack with exactly the variables the code passes. Catches a text added
/// in the code but forgotten in the content (risk 1 of the journal).
void main() {
  final source =
      jsonDecode(File('docs/quiz/textes/textes-quiz.json').readAsStringSync())
          as Map<String, dynamic>;

  test('keys are declared once', () {
    final names = QuizTextKeys.all.map((k) => '$k').toList();
    expect(names.toSet().length, names.length);
  });

  for (final textKey in QuizTextKeys.all) {
    test('$textKey exists with its variables', () {
      final section = source[textKey.section];
      expect(section, isA<Map<String, dynamic>>(), reason: 'section');
      final text = (section as Map<String, dynamic>)[textKey.key];
      expect(text, isA<String>(), reason: 'missing in textes-quiz.json');
      final variables = RegExp(
        r'\{(\w+)\}',
      ).allMatches(text as String).map((m) => m.group(1)!).toSet();
      expect(variables, textKey.variables);
    });
  }
}
