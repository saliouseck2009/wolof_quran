// Acceptance tests of the results and medals of the surah tests
// (BRIEF-PHASE-5.md, section 8; PROPOSITION-BLOC-C-PHASE-5.md, section 8).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/repositories/quiz/epreuve_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_texts_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/surah_facts_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/surah_test_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_test.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_rules_repository.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_game_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/surah_test_usecases.dart';

import '../../support/quiz/quiz_game_harness.dart';

class _Rules implements QuizRulesRepository {
  _Rules(this.value);
  QuizRules value;
  @override
  Future<QuizRules> rules() async => value;
}

void main() {
  late QuizGameHarness h;
  late EpreuveRepositoryImpl epreuve;
  late SurahTestRepositoryImpl tests;
  late _Rules rules;
  late LoadSurahTestUseCase load;
  late StartSurahTestUseCase start;

  setUp(() async {
    h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve'],
    );
    epreuve = EpreuveRepositoryImpl(h.dist.store);
    tests = SurahTestRepositoryImpl(() async => h.database.db);
    rules = _Rules(await h.rules.rules());
    load = LoadSurahTestUseCase(
      epreuve,
      SurahFactsRepositoryImpl(h.dist.store),
      tests,
      h.progress,
      rules,
    );
    start = StartSurahTestUseCase(
      epreuve,
      tests,
      QuizTextsRepositoryImpl(h.dist.store),
      h.progress,
      rules,
      h.clock,
      random: Random(5),
    );
  });
  tearDown(() => h.dispose());

  /// Plays a test with [wrong] mistakes at its start.
  Future<QuizSession> play(SurahTestPart part, {int wrong = 0}) async {
    var session = await start(part);
    for (var i = 0; session.current != null; i++) {
      session = (await h.answer(session, correct: i >= wrong)).session;
    }
    return session;
  }

  const first = SurahTestPart(36, 1, 60);
  const second = SurahTestPart(36, 61, 83);

  test('Ya-Sin: the medal comes with the last part only', () async {
    await play(first);
    var yasin = await load(36);
    expect(yasin.name, 'Ya-Sin');
    expect((yasin.passedCount, yasin.parts.length), (1, 2));
    expect(yasin.medalAt, isNull);

    await play(second, wrong: 1);
    yasin = await load(36);
    expect(yasin.passedCount, 2);
    expect(yasin.medalAt, isNotNull);
  });

  test('parts can be played in any order', () async {
    await play(second);
    expect((await load(36)).medalAt, isNull);
    await play(first);
    expect((await load(36)).medalAt, isNotNull);
  });

  test('failing one part keeps the other, asks to read the mistakes, then '
      'draws other verses', () async {
    await play(first);
    final failed = await play(second, wrong: 2);
    var yasin = await load(36);
    expect(yasin.parts[0].passed, isTrue);
    expect(yasin.parts[1].passed, isFalse);
    expect(yasin.parts[1].reviewPending, isTrue);
    expect(yasin.medalAt, isNull);
    expect(
      await LoadSurahTestMistakesUseCase(h.progress)(second),
      hasLength(2),
    );

    // Leaving and coming back does not skip the reading.
    await expectLater(start(second), throwsStateError);
    await tests.markReviewed(second);
    final again = await start(second);
    expect(
      {
        for (final i in again.items) i.link.ayah,
      }.intersection({for (final i in failed.items) i.link.ayah}),
      isEmpty,
    );
  });

  test('Al-Mulk: 7 of 8 passes, 6 does not', () async {
    const mulk = SurahTestPart(67, 1, 30);
    await play(mulk, wrong: 2);
    expect((await load(67)).medalAt, isNull);
    await tests.markReviewed(mulk);
    await play(mulk, wrong: 1);
    final overview = await load(67);
    expect(overview.medalAt, isNotNull);
    expect(overview.parts.single.result!.bestScore, 7);
  });

  test('Al-Ikhlas is won on its three playable verses', () async {
    final session = await play(const SurahTestPart(112, 1, 4));
    expect(session.items, hasLength(3));
    expect((await tests.medals()).keys, [112]);
  });

  test('a passed test stays passed after a worse try', () async {
    const mulk = SurahTestPart(67, 1, 30);
    await play(mulk);
    final earned = (await load(67)).medalAt;
    await play(mulk, wrong: 5);
    final overview = await load(67);
    expect(overview.parts.single.passed, isTrue);
    expect(overview.parts.single.reviewPending, isFalse);
    expect(overview.medalAt, earned);
  });

  test('changing the size of the parts takes no medal back', () async {
    await play(first);
    await play(second);
    rules.value = QuizRules(
      reviewStepsDays: rules.value.reviewStepsDays,
      errorReturnStep: rules.value.errorReturnStep,
      hintKeepsStep: rules.value.hintKeepsStep,
      stars: rules.value.stars,
      games: rules.value.games,
      activeWaves: rules.value.activeWaves,
      surahTest: const SurahTestRules(partVerses: 30),
    );
    final yasin = await load(36);
    expect(yasin.parts, hasLength(3));
    expect(yasin.medalAt, isNotNull);
  });

  test('left halfway, the test resumes at the same question', () async {
    final session = await start(first);
    final after = (await h.answer(session, correct: true)).session;
    final resumed = await start(first);
    expect((resumed.id, resumed.current), (session.id, after.current));
    expect((await load(36)).parts.first.inProgress, isTrue);
  });

  test('the verses shown are discovered, once', () async {
    final session = await start(first);
    await h.answer(session, correct: true);
    final refs = session.items.first.context['choice_refs']!.split(',');
    expect(refs, hasLength(3));
    expect((await tests.discoveredVerses()).keys, unorderedEquals(refs));
  });

  test('a mistake is asked again tomorrow in the revision', () async {
    final session = await start(first);
    await h.answer(session, correct: false);
    h.nextDay();
    final revision = await StartRevisionUseCase(
      h.recits,
      h.rules,
      h.progress,
      h.clock,
      epreuve: epreuve,
      texts: QuizTextsRepositoryImpl(h.dist.store),
    )();
    expect(
      revision!.items.single.knowledgeKey,
      session.items.first.knowledgeKey,
    );
  });

  test('« Recommencer à zéro » erases tests, medals and verses', () async {
    await play(const SurahTestPart(112, 1, 4));
    await h.progress.clear();
    expect(await tests.medals(), isEmpty);
    expect(await tests.results(112), isEmpty);
    expect(await tests.discoveredVerses(), isEmpty);
  });
}
