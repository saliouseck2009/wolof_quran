import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_texts.dart';

void main() {
  const sections = {
    'numeros': {'sus_un': '{n} one {total}', 'sus': '{n} many {total}'},
  };

  List<String> counted(String language) => [
    for (final n in [0, 1, 2])
      countedText(
        QuizTexts(sections, language: language),
        n,
        one: QuizTextKeys.numerosSusUn,
        many: QuizTextKeys.numerosSus,
        also: const {'total': 6},
      ),
  ];

  test('zero takes the singular in French', () {
    expect(counted('fr'), ['0 one 6', '1 one 6', '2 many 6']);
  });

  test('zero takes the plural in English', () {
    expect(counted('en'), ['0 many 6', '1 one 6', '2 many 6']);
  });
}
