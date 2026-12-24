import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/models/quiz/quiz_rules_model.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_rules_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_texts_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_content_unavailable.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';

import '../../../support/quiz/installed_dist.dart';

void main() {
  late InstalledDist dist;

  setUpAll(() async => dist = await InstalledDist.create());
  tearDownAll(() => dist.dispose());

  group('rules', () {
    test('reads the installed regles pack', () async {
      final rules = await QuizRulesRepositoryImpl(dist.store).rules();

      expect(rules.reviewStepsDays, [1, 3, 7, 21]);
      expect(rules.errorReturnStep, 1);
      expect(rules.hintKeepsStep, isTrue);
      expect(rules.stars[3], 'tout trouvé seul');
      expect(rules.isGameEnabled('recits'), isTrue);
      expect(rules.isGameEnabled('revision'), isTrue);
      expect(rules.isGameEnabled('devine'), isFalse);
      expect(rules.isGameEnabled('unknown'), isFalse);
      expect(rules.isGameEnabled('question_du_jour'), isTrue);
      expect(rules.isGameEnabled('manche_rapide'), isTrue);
      expect(rules.quickRoundQuestionCount, 3);
      expect(rules.audioWifiOnlyByDefault, isTrue);
    });

    test('« Seulement en Wi-Fi » by default comes from regles.audio', () {
      expect(
        QuizRulesModel.fromJson({
          'audio': {'wifi_seulement_par_defaut': false},
        }).audioWifiOnlyByDefault,
        isFalse,
      );
      expect(
        QuizRulesModel.fromJson({
          'audio': {'wifi_seulement_par_defaut': 'oui'},
        }).audioWifiOnlyByDefault,
        isTrue,
      );
    });

    test('the mastery path: an absurd size keeps its default', () {
      MasteryRules of(Object? json) =>
          QuizRulesModel.fromJson({'maitrise': json}).mastery;
      const defaults = MasteryRules();
      expect(of(null), defaults);
      expect(of({'versets_par_etape': 0, 'propositions': 9}), defaults);
      // Two choices would be won by luck, five do not fit the screen.
      expect(of({'propositions': 2, 'propositions_verset_long': 5}), defaults);
      expect(of({'versets_par_etape': 5}).stepVerses, 5);
      expect(of({'propositions': 3}).choices, 3);
      for (final days in [
        null,
        30,
        <int>[],
        [30, 10],
        [0, 30],
        ['30'],
      ]) {
        expect(of({'entretien_jours': days}).checkDays, [30, 90, 180]);
      }
      expect(
        of({
          'entretien_jours': [7, 60],
        }).checkDays,
        [7, 60],
      );
    });

    test('the defaults match the published pack', () async {
      expect(
        await QuizRulesRepositoryImpl(dist.store).rules(),
        isA<QuizRules>()
            .having(
              (r) => r.reviewStepsDays,
              'steps',
              QuizRules.defaults.reviewStepsDays,
            )
            .having(
              (r) => r.errorReturnStep,
              'error step',
              QuizRules.defaults.errorReturnStep,
            )
            .having(
              (r) => r.hintKeepsStep,
              'hint',
              QuizRules.defaults.hintKeepsStep,
            )
            .having((r) => r.stars, 'stars', QuizRules.defaults.stars),
      );
    });

    test('defaults when the pack is not installed', () async {
      final empty = await InstalledDist.empty();
      addTearDown(empty.dispose);

      expect(
        await QuizRulesRepositoryImpl(empty.store).rules(),
        QuizRules.defaults,
      );
    });

    test('an invalid remote value falls back to its default', () {
      final rules = QuizRulesModel.fromJson({
        'revision': {
          'paliers_jours': [3, 1],
          'erreur_retour_palier': 9,
          'indice_meme_palier': 'yes',
        },
      });

      expect(rules.reviewStepsDays, [1, 3, 7, 21]);
      expect(rules.errorReturnStep, 1);
      expect(rules.hintKeepsStep, isTrue);
    });

    test('other valid steps are taken as they are', () {
      final rules = QuizRulesModel.fromJson({
        'revision': {
          'paliers_jours': [2, 5, 10],
          'erreur_retour_palier': 2,
          'indice_meme_palier': false,
        },
      });

      expect(rules.reviewStepsDays, [2, 5, 10]);
      expect(rules.errorReturnStep, 2);
      expect(rules.hintKeepsStep, isFalse);
    });
  });

  group('texts', () {
    test('reads a text by section and key', () async {
      final texts = await QuizTextsRepositoryImpl(dist.store).texts();

      expect(texts.get('question', 'bravo'), 'Bravo !');
      expect(texts.has('_info', 'x'), isFalse);
      expect(
        texts.get('etats_vides', 'recit_pas_commence', {'n': 9}),
        'Pas encore commencé · 9 étoiles à gagner',
      );
      expect(
        texts.get('bilans', 'medaille_progression', {
          'prophete': 'Musa',
          'm': 2,
          'total': 3,
        }),
        'Médaille de Musa · 2 manches sur 3',
      );
    });

    test('a missing key is shown as section.key', () async {
      final texts = await QuizTextsRepositoryImpl(dist.store).texts();

      expect(texts.get('question', 'nope'), 'question.nope');
    });

    test('not installed: QuizContentUnavailable', () async {
      final empty = await InstalledDist.empty();
      addTearDown(empty.dispose);

      await expectLater(
        QuizTextsRepositoryImpl(empty.store).texts(),
        throwsA(isA<QuizContentUnavailable>()),
      );
    });

    test('a missing variable stays as written and is reported', () {
      final missing = <String>[];

      final text = formatQuizText('Bonne réponse : {reponse} ({n})', {
        'n': 2,
      }, onMissing: missing.add);

      expect(text, 'Bonne réponse : {reponse} (2)');
      expect(missing, ['reponse']);
    });
  });
}
