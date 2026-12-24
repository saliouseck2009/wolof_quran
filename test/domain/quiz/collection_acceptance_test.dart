// Acceptance tests of the collection, on the real content. A surah is won
// with its number (N1 to N4 of PROPOSITION-MAITRISE-SOURATE.md, section 11,
// which replace the « three facts » of BRIEF-PHASE-5.md, section 8). Make
// them pass by fixing the code, never by weakening one.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/answer_outcome.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/progress_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_facts_catalog.dart';
import 'package:wolof_quran/domain/usecases/quiz/collection_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/numbers_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_game_usecases.dart';

import '../../support/quiz/numbers_play.dart';
import '../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness h;

  setUp(() async {
    h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates'],
    );
  });
  tearDown(() => h.dispose());

  Future<SurahCollection> load() async => (await h.collection())!;

  StartCollectionUseCase start([int seed = 3]) => StartCollectionUseCase(
    h.surahFacts,
    h.collection,
    h.rules,
    h.progress,
    h.clock,
    random: Random(seed),
  );

  /// Plays a training on the meanings to its end.
  Future<QuizSession> play(QuizSession session) async {
    var current = session;
    while (current.current != null) {
      current = (await h.answer(current, correct: true)).session;
    }
    return current;
  }

  /// Misses a question about [surah] in a challenge.
  Future<void> miss(int surah, SurahFactKind kind) async {
    final catalog = (await h.surahFacts.catalog())!;
    final now = h.clock.nowUtc();
    final session = await h.progress.createSession(
      QuizSession(
        id: 'seed',
        kind: QuizSessionKind.challenge,
        ref: 'seed',
        contentVersion: catalog.contentVersion,
        rules: ProgressRules.from(await h.rules.rules()),
        params: QuizGameParams.collection,
        items: [
          surahItem(catalog.questionsOf(surah, kind).first, random: Random(1)),
        ],
        queue: const [QueueEntry(0)],
        position: 0,
        streak: 0,
        pendingHelp: HelpUsage.none,
        status: QuizSessionStatus.inProgress,
        result: null,
        answers: const [],
        createdAt: now,
        updatedAt: now,
      ),
    );
    await h.answer(session, correct: false);
  }

  test('63 names have a meaning to find, 51 have none', () async {
    final collection = await load();
    expect(collection.surahs, hasLength(114));
    expect(collection.surahs.where((s) => s.meaning != null), hasLength(63));
    final mulk = collection.of(67);
    expect((mulk.name, mulk.meaning), ('Al-Mulk', 'La royauté'));
    expect(collection.isEmpty, isTrue);
  });

  test('every number and name asked is the right one', () async {
    final catalog = (await h.surahFacts.catalog())!;
    for (var surah = 1; surah <= 114; surah++) {
      final number = catalog.questionsOf(surah, SurahFactKind.number).single;
      expect(number.choices.singleWhere((c) => c.correct).text, '$surah');
      expect(number.question, contains(catalog.names[surah]));
      final name = catalog.questionsOf(surah, SurahFactKind.name).single;
      expect(name.question, contains('$surah'));
    }
  });

  test('a surah is won with its number alone, on another day than the one '
      'it was learned, and stays won after a mistake', () async {
    const group = NumberGroup(1, 6);
    await h.learnNumbers(group);
    expect((await load()).completedCount, 0);
    expect((await load()).of(1).state, SurahCollectionState.inProgress);
    h.nextDay();
    await h.confirmNumbers();
    var collection = await load();
    expect(collection.completedCount, 6);
    expect(collection.of(1).completed, isTrue);
    // Its meaning is still to find: it was not needed.
    expect(collection.of(2).meaningToFind, isTrue);

    h.nextDay(31);
    await h.playNumbers(await h.numbers.start.check(), right: (_) => false);
    collection = await load();
    expect(collection.completedCount, 6);
    expect(collection.needsRefresh, isTrue);
  });

  test('a training asks ten meanings on ten surahs, those still to find '
      'first', () async {
    final session = await play(await start()());
    expect(session.isCompleted, isTrue);
    expect(session.items, hasLength(10));
    final first = {for (final i in session.items) i.context['surah']};
    expect(first, hasLength(10));
    expect(
      session.items.map((i) => surahFactOf(i).$2),
      everyElement(SurahFactKind.meaning),
    );

    final second = await start(4)();
    expect(
      first.intersection({for (final i in second.items) i.context['surah']}),
      isEmpty,
    );
  });

  test('from the page of a surah, its own meaning comes first', () async {
    final session = await start()(surah: 67);
    expect(surahFactOf(session.items.first), (67, SurahFactKind.meaning));
    await h.answer(session, correct: true);
    final mulk = (await load()).of(67);
    expect((mulk.meaningFound, mulk.completed), (true, false));
    expect(mulk.state, SurahCollectionState.inProgress);
    expect(mulk.stepsDone, 0);
  });

  test('a training left halfway resumes at the same question', () async {
    final session = await start()();
    final after = (await h.answer(session, correct: true)).session;
    final resumed = await start(8)();
    expect(resumed.id, session.id);
    expect(resumed.current, after.current);
  });

  test('a few trainings find the 63 meanings, and win no surah', () async {
    for (var i = 0; i < 7; i++) {
      final session = await start(i)();
      expect({
        for (final item in session.items) item.context['surah'],
      }, hasLength(session.items.length));
      await play(session);
    }
    final collection = await load();
    expect(collection.surahs.where((s) => s.meaningToFind), isEmpty);
    expect(collection.completedCount, 0);
  });

  test('a mistake comes back in the revision of tomorrow, playable', () async {
    await miss(67, SurahFactKind.number);
    h.nextDay();
    final revision = await StartRevisionUseCase(
      h.recits,
      h.rules,
      h.progress,
      h.clock,
      surahFacts: h.surahFacts,
      random: Random(1),
    )();
    final item = revision!.items.single;
    expect(item.knowledgeKey, KnowledgeKey.sourate('num-067:numero'));
    expect(item.correctChoice.text, '67');
  });

  test('the meaning comes back with its other wording', () async {
    final catalog = (await h.surahFacts.catalog())!;
    expect(catalog.questionsOf(67, SurahFactKind.meaning), hasLength(2));
    final session = await start()(surah: 67);
    final asked = session.items.first.questionId;
    final card = (await h.answer(session, correct: false)).card!;
    final item = surahReviewItem(card, catalog, Random(1))!;
    expect(item.questionId, isNot(asked));
    expect(item.reformulated, isTrue);
    expect(item.knowledgeKey, session.items.first.knowledgeKey);
  });

  test('« Recommencer à zéro » empties the collection', () async {
    await h.learnNumbers(const NumberGroup(1, 6));
    expect((await load()).isEmpty, isFalse);
    await h.progress.clear();
    expect((await load()).isEmpty, isTrue);
  });
}
