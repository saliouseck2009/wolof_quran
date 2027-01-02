import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/english_verses.dart';
import 'package:wolof_quran/data/models/quiz/quiz_rules_model.dart';
import 'package:wolof_quran/data/repositories/quiz/devine_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/epreuve_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_rules_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_texts_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/recits_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/surah_facts_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';
import 'package:wolof_quran/domain/entities/quiz/recits_catalog.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_facts_catalog.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_rules_repository.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_language_usecase.dart';

import '../../../support/quiz/installed_dist.dart';

class _Rules implements QuizRulesRepository {
  final QuizRules value;

  const _Rules(this.value);

  @override
  Future<QuizRules> rules() async => value;
}

void main() {
  late InstalledDist dist;
  setUpAll(() async {
    dist = await InstalledDist.create(
      packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve', 'devine'],
    );
  });
  tearDownAll(() => dist.dispose());

  Future<String> english() async => 'en';

  group('The language of the quiz', () {
    Future<String> of(String app, Map<String, dynamic> rules) =>
        QuizLanguageUseCase(
          () async => app,
          _Rules(QuizRulesModel.fromJson(rules)),
        )();

    test('is French until the content opens another one', () async {
      expect(await of('en', const {}), 'fr');
      expect(await of('ar', const {}), 'fr');
      expect(await of('fr', const {}), 'fr');
    });

    test('follows the app once its language is open', () async {
      const open = {
        'langues': ['fr', 'en'],
      };
      expect(await of('en', open), 'en');
      expect(await of('fr', open), 'fr');
      expect(await of('ar', open), 'fr');
    });

    test('cannot lose French, whatever the content says', () async {
      expect(await of('fr', const {'langues': <String>[]}), 'fr');
      expect(await of('fr', const {'langues': 'en'}), 'fr');
    });

    test('is French only in the content of the repository: English waits for '
        'its human reader', () async {
      final rules = await QuizRulesRepositoryImpl(dist.store).rules();
      expect(rules.languages, {'fr'});
    });
  });

  test('changing the language reads the content again, both ways', () async {
    var language = 'fr';
    final texts = QuizTextsRepositoryImpl(
      dist.store,
      language: () async => language,
    );
    expect((await texts.texts()).of(QuizTextKeys.questionBravo), 'Bravo !');
    language = 'en';
    final changed = await texts.texts();
    expect(changed.of(QuizTextKeys.questionBravo), 'Well done!');
    expect(changed.language, 'en');
    language = 'fr';
    expect((await texts.texts()).of(QuizTextKeys.questionBravo), 'Bravo !');
  });

  test('every screen text has its English, with the same variables', () async {
    final french = await QuizTextsRepositoryImpl(dist.store).texts();
    final texts = await QuizTextsRepositoryImpl(
      dist.store,
      language: english,
    ).texts();
    final accents = RegExp('[éèêàùçôûœ«»]');
    for (final key in QuizTextKeys.all) {
      final variables = {for (final name in key.variables) name: '#'};
      final text = texts.of(key, variables);
      expect(texts.has(key.section, key.key), isTrue, reason: '$key');
      expect(accents.hasMatch(text), isFalse, reason: '$key: $text');
      for (final name in key.variables) {
        expect(
          texts.of(key, {...variables, name: '@@'}).contains('@@'),
          french.of(key, {...variables, name: '@@'}).contains('@@'),
          reason: '$key {$name}',
        );
      }
    }
  });

  test(
    'a story keeps its questions, its rounds and its right answers',
    () async {
      final french = await RecitsRepositoryImpl(dist.store).catalog();
      final catalog = await RecitsRepositoryImpl(
        dist.store,
        language: english,
      ).catalog();
      int right(List<QuizChoice> choices) =>
          choices.indexWhere((choice) => choice.correct);
      for (final recit in french.recits) {
        final translated = catalog.recit(recit.id)!;
        expect(translated.mancheIds, recit.mancheIds);
        for (final id in recit.mancheIds) {
          expect(catalog.manche(id)!.title, isNot(french.manche(id)!.title));
          expect(
            catalog.roundQuestions(id).map((question) => question.id),
            french.roundQuestions(id).map((question) => question.id),
            reason: id,
          );
        }
      }
      for (final question in french.questions) {
        final translated = catalog.question(question.id)!;
        expect(translated.question, isNot(question.question));
        expect(translated.explanation, isNot(question.explanation));
        expect(right(translated.choices), right(question.choices));
        expect(
          catalog.translation(question.link.surah, question.link.ayah),
          englishVerses['${question.link.surah}:${question.link.ayah}'],
        );
      }
    },
  );

  test('the surahs keep their names, their questions and their answers, with '
      'the meaning in English', () async {
    final french = (await SurahFactsRepositoryImpl(dist.store).catalog())!;
    final catalog = (await SurahFactsRepositoryImpl(
      dist.store,
      language: english,
    ).catalog())!;
    expect(catalog.names, french.names);
    expect(catalog.meanings.keys, french.meanings.keys);
    expect(catalog.meanings[2], 'The cow');
    expect(
      catalog.general.map((fact) => fact.id),
      french.general.map((fact) => fact.id),
    );
    List<Object> asked(SurahFactsCatalog catalog, int surah) => [
      for (final kind in catalog.kindsOf(surah))
        for (final question in catalog.questionsOf(surah, kind))
          (kind, question.id, question.choices.indexWhere((c) => c.correct)),
    ];
    for (var surah = 1; surah <= SurahFactsCatalog.surahCount; surah++) {
      expect(asked(catalog, surah), asked(french, surah), reason: '$surah');
    }
  });

  test('every note of « Devine la sourate » has its English, for the same '
      'passage', () async {
    final french = await DevineRepositoryImpl(dist.store).catalog();
    final catalog = await DevineRepositoryImpl(
      dist.store,
      language: english,
    ).catalog();
    expect(catalog.excerpts, hasLength(french.excerpts.length));
    for (final excerpt in french.excerpts) {
      final translated = catalog.byId(excerpt.id)!;
      expect(
        (translated.surah, translated.startAyah, translated.endAyah),
        (excerpt.surah, excerpt.startAyah, excerpt.endAyah),
      );
      expect(translated.note, isNot(excerpt.note), reason: excerpt.id);
    }
    expect(
      catalog.byId('dv-70-facile')!.note,
      'The opening mentions the request for a punishment that nothing can '
      'prevent.',
    );
  });

  test('a question whose verses read the same is left out, in that language '
      'only', () async {
    final french = await EpreuveRepositoryImpl(dist.store).catalog();
    final catalog = await EpreuveRepositoryImpl(
      dist.store,
      language: english,
    ).catalog();
    // Its two wrong answers, 82:17 and 82:18, read the same in English.
    expect(french.byId('s77-v14-A'), isNotNull);
    expect(catalog.byId('s77-v14-A'), isNull);
    // 79:15 and 20:9 read the same in French: "Le récit de Moïse…".
    final alike = ['s79-v15-A', 's79-v15-B', 's20-v9-A', 's20-v9-B'];
    expect(alike.map(french.byId), everyElement(isNull));
    expect(french.questions, hasLength(11284 - 35));
    expect(french.questions.length - catalog.questions.length, 30);
    expect(catalog.translations, hasLength(6236));
  });

  test('the word before a name follows it', () {
    const french = QuizTexts({
      's': {
        'de': 'Récit de {prophete}',
        'avec': 'Continue avec {prophete}',
        'sur': 'Encore {n} questions sur {prophete}',
      },
    });
    String of(QuizTexts texts, String key, String name) =>
        texts.get('s', key, {'prophete': name, 'n': 3});
    expect(of(french, 'de', 'Musa'), 'Récit de Musa');
    expect(of(french, 'de', 'Adam'), 'Récit d’Adam');
    expect(
      of(french, 'de', 'Gens de la caverne'),
      'Récit des Gens de la caverne',
    );
    expect(
      of(french, 'avec', 'Gens de la caverne'),
      'Continue avec les Gens de la caverne',
    );
    expect(
      of(french, 'sur', 'Gens de la caverne'),
      'Encore 3 questions sur les Gens de la caverne',
    );
    const texts = QuizTexts({
      's': {'of': 'Story of {prophete}'},
    }, language: 'en');
    expect(of(texts, 'of', 'Adam'), 'Story of Adam');
    expect(
      of(texts, 'of', 'People of the Cave'),
      'Story of the People of the Cave',
    );
  });
}
