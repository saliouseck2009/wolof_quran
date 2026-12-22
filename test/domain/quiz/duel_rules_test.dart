import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/data/models/quiz/quiz_rules_model.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_settings_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/duel_match.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';

QuizRules _rules(Map<String, Object?> duel) => QuizRulesModel.fromJson({
  'jeux': {'duel': duel},
});

void main() {
  test('points, time and lengths come from the rules', () {
    final rules = _rules({
      'active': true,
      'vague': 3,
      'questions': [3, 6],
      'chrono_s': 30,
      'points_juste': 20,
      'bonus_rapidite': 0,
    });
    expect(rules.duelQuestionCounts, [3, 6]);
    expect(
      rules.duel,
      const DuelRules(
        right: 20,
        speedBonus: 0,
        questionTime: Duration(seconds: 30),
      ),
    );
  });

  test('missing or absurd values fall back to the code', () {
    for (final duel in <Map<String, Object?>>[
      {},
      {'questions': <int>[], 'chrono_s': 0, 'points_juste': 0},
      {'questions': 'cinq', 'chrono_s': 'x', 'bonus_rapidite': -5},
    ]) {
      final rules = _rules(duel);
      expect(rules.duelQuestionCounts, [5, 10]);
      expect(rules.duel, const DuelRules());
    }
  });

  test('the first names are kept on the phone, until the reset', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = QuizSettingsRepositoryImpl(
      await SharedPreferences.getInstance(),
    );
    expect((await repository.settings()).duelNames, ('', ''));
    await repository.save(const QuizSettings(duelNames: ('Awa', '')));
    expect((await repository.settings()).duelNames, ('Awa', ''));
    await repository.reset();
    expect((await repository.settings()).duelNames, ('', ''));
  });
}
