import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/data/models/quiz/quiz_rules_model.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_settings_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';

QuizRules _rules(Map<String, Object?> challenge) => QuizRulesModel.fromJson({
  'jeux': {'defi': challenge},
});

void main() {
  test('lives and timer come from the rules', () {
    final rules = _rules({
      'active': true,
      'vague': 3,
      'vies': 4,
      'chrono_s': 20,
      'chrono_par_defaut': true,
    });
    expect(rules.challengeLives, 4);
    expect(rules.challengeTimerSeconds, 20);
    expect(rules.challengeTimerByDefault, isTrue);
  });

  test('missing or absurd values fall back to the code', () {
    for (final challenge in <Map<String, Object?>>[
      {},
      {'vies': 0, 'chrono_s': 0, 'chrono_par_defaut': 'oui'},
      {'vies': 'trois', 'chrono_s': -3},
    ]) {
      final rules = _rules(challenge);
      expect(rules.challengeLives, 3);
      expect(rules.challengeTimerSeconds, 15);
      expect(rules.challengeTimerByDefault, isFalse);
    }
  });

  test('the timer follows the rules until the user chooses', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = QuizSettingsRepositoryImpl(
      await SharedPreferences.getInstance(),
    );
    final fresh = await repository.settings();
    expect(fresh.timed(true), isTrue);
    expect(fresh.timed(false), isFalse);
    await repository.save(fresh);
    expect((await repository.settings()).challengeTimer, isNull);
    await repository.save(const QuizSettings(challengeTimer: false));
    expect((await repository.settings()).timed(true), isFalse);
    await repository.reset();
    expect((await repository.settings()).challengeTimer, isNull);
  });

  test('the lives are kept in the saved game', () {
    const params = QuizGameParams.challenge(3);
    expect(QuizGameParams.fromJson(params.toJson()), params);
    expect(params.helpsAllowed, isFalse);
    expect(params.sendsToRevision, isTrue);
    expect(QuizGameParams.revision.toJson().containsKey('lives'), isFalse);
  });
}
