// Acceptance tests of the collection (BRIEF-PHASE-5.md, section 8), on the
// real content. Make them pass by fixing the code, never by weakening one.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/repositories/quiz/surah_facts_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_facts_catalog.dart';
import 'package:wolof_quran/domain/usecases/quiz/collection_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_game_usecases.dart';

import '../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness h;
  late SurahFactsRepositoryImpl facts;
  late LoadCollectionUseCase load;

  setUp(() async {
    h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates'],
    );
    facts = SurahFactsRepositoryImpl(h.dist.store);
    load = LoadCollectionUseCase(facts, h.progress);
  });
  tearDown(() => h.dispose());

  StartCollectionUseCase start([int seed = 3]) => StartCollectionUseCase(
    facts,
    h.rules,
    h.progress,
    h.clock,
    random: Random(seed),
  );

  /// Plays [session] to its end; [right] decides each answer.
  Future<QuizSession> play(
    QuizSession session, {
    bool Function(QuizItem item)? right,
  }) async {
    var current = session;
    while (current.current != null) {
      final item = current.items[current.current!.itemIndex];
      final result = await h.answer(
        current,
        correct: right?.call(item) ?? true,
      );
      current = result.session;
    }
    return current;
  }

  test('63 surahs have three facts, 51 have two', () async {
    final surahs = (await load())!.surahs;
    expect(surahs, hasLength(114));
    expect(surahs.where((s) => s.facts.length == 3), hasLength(63));
    expect(surahs.where((s) => s.facts.length == 2), hasLength(51));
    final mulk = surahs[66];
    expect((mulk.name, mulk.meaning), ('Al-Mulk', 'La royauté'));
  });

  test('every number and name asked is the right one', () async {
    final catalog = (await facts.catalog())!;
    for (var surah = 1; surah <= 114; surah++) {
      final number = catalog.questionsOf(surah, SurahFactKind.number).single;
      expect(number.choices.singleWhere((c) => c.correct).text, '$surah');
      expect(number.question, contains(catalog.names[surah]));
      final name = catalog.questionsOf(surah, SurahFactKind.name).single;
      expect(name.question, contains('$surah'));
    }
  });

  test('the number and the name are two facts: finding one leaves the '
      'other to find', () async {
    final session = await start()(surah: 67);
    expect(surahFactOf(session.items.first), (67, SurahFactKind.number));
    await h.answer(session, correct: true);
    final mulk = (await load())!.of(67);
    expect(mulk.facts, {
      SurahFactKind.number: true,
      SurahFactKind.name: false,
      SurahFactKind.meaning: false,
    });
    expect(mulk.state, SurahCollectionState.inProgress);
  });

  test('a surah is complete after its three facts and stays so after a '
      'mistake in the revision', () async {
    for (final kind in SurahFactKind.values) {
      final session = await start()(surah: 67);
      expect(surahFactOf(session.items.first), (67, kind));
      await h.answer(session, correct: true);
    }
    expect((await load())!.of(67).completed, isTrue);
    expect((await load())!.completedCount, 1);

    // Missed later on: the card comes back, the surah stays.
    final again = await start(9)(surah: 67);
    final wrong = await h.answer(again, correct: false);
    expect(wrong.card, isNotNull);
    expect((await load())!.of(67).completed, isTrue);
  });

  test('a training has ten questions on ten surahs, the started ones '
      'first', () async {
    var session = await start()();
    expect(session.items, hasLength(10));
    expect({for (final i in session.items) i.context['surah']}, hasLength(10));
    final first = {for (final i in session.items) i.context['surah']};
    session = await play(session);
    expect(session.isCompleted, isTrue);

    final second = await start(4)();
    expect({for (final i in second.items) i.context['surah']}, first);
    final known = await h.progress.correctKnowledgeKeys('sourate:');
    for (final item in second.items) {
      expect(known, isNot(contains(item.knowledgeKey.value)));
    }
  });

  test('a training left halfway resumes at the same question', () async {
    final session = await start()();
    final after = (await h.answer(session, correct: true)).session;
    final resumed = await start(8)();
    expect(resumed.id, session.id);
    expect(resumed.current, after.current);
  });

  test('100 series complete the 114 surahs without a repeated surah in a '
      'series', () async {
    for (var i = 0; i < 100; i++) {
      final session = await start(i)();
      expect({
        for (final item in session.items) item.context['surah'],
      }, hasLength(session.items.length));
      await play(session);
      if ((await load())!.completedCount == 114) break;
    }
    expect((await load())!.completedCount, 114);
  });

  test('a mistake comes back in the revision of tomorrow, playable', () async {
    final session = await start()(surah: 67);
    await h.answer(session, correct: false);
    h.nextDay();
    final revision = await StartRevisionUseCase(
      h.recits,
      h.rules,
      h.progress,
      h.clock,
      surahFacts: facts,
      random: Random(1),
    )();
    final item = revision!.items.single;
    expect(item.knowledgeKey, KnowledgeKey.sourate('num-067:numero'));
    expect(item.correctChoice.text, '67');
  });

  test('the meaning comes back with its other wording', () async {
    final catalog = (await facts.catalog())!;
    final questions = catalog.questionsOf(67, SurahFactKind.meaning);
    expect(questions, hasLength(2));
    for (final kind in [SurahFactKind.number, SurahFactKind.name]) {
      await h.answer(await start()(surah: 67), correct: true);
      expect((await load())!.of(67).facts[kind], isTrue);
    }
    final session = await start()(surah: 67);
    final asked = session.items.first.questionId;
    final card = (await h.answer(session, correct: false)).card!;
    final item = surahReviewItem(card, catalog, Random(1))!;
    expect(item.questionId, isNot(asked));
    expect(item.reformulated, isTrue);
    expect(item.knowledgeKey, session.items.first.knowledgeKey);
  });

  test('« Recommencer à zéro » empties the collection', () async {
    await h.answer(await start()(surah: 1), correct: true);
    expect((await load())!.isEmpty, isFalse);
    await h.progress.clear();
    expect((await load())!.isEmpty, isTrue);
  });
}
