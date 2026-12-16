import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';

void main() {
  const texts = QuizTexts({
    'question': {'carte': 'Récit de {prophete} · {n}/{total}'},
    'bilans': {'medaille': 'Médaille de {prophete}', 'de': 'De {prophete}'},
  });

  test('« de » before a name starting with a vowel is elided', () {
    expect(
      texts.get('question', 'carte', {'prophete': 'Adam', 'n': 1, 'total': 4}),
      'Récit d’Adam · 1/4',
    );
    expect(
      texts.get('bilans', 'medaille', {'prophete': 'Ibrahim'}),
      'Médaille d’Ibrahim',
    );
    expect(texts.get('bilans', 'de', {'prophete': 'Ayyub'}), 'D’Ayyub');
  });

  test('other names keep « de »', () {
    for (final name in ['Musa', 'Hud', 'Yunus', 'Nuh', 'Sulayman']) {
      expect(
        texts.get('bilans', 'medaille', {'prophete': name}),
        'Médaille de $name',
      );
    }
  });
}
