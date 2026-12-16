import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/recit_overview_usecase.dart';

import '../../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness h;

  setUp(() async => h = await QuizGameHarness.create());
  tearDown(() => h.dispose());

  Future<QuizSession> finish(QuizSession session, {bool correct = true}) async {
    var s = session;
    while (s.current != null) {
      s = (await h.answer(s, correct: correct)).session;
    }
    return s;
  }

  group('quick round', () {
    test('3 variant 1 questions, never answered first', () async {
      await finish(await h.startManche('m-musa-1'));

      final round = await h.startQuickRound(recitId: 'musa');

      expect(round.kind, QuizSessionKind.quickRound);
      expect(round.items, hasLength(3));
      for (final item in round.items) {
        expect(item.questionId, endsWith('-v1'));
        expect(item.questionId, startsWith('musa-'));
        expect(
          ['musa-MS01-v1', 'musa-MS02-v1', 'musa-MS03-v1', 'musa-MS04-v1'],
          isNot(contains(item.questionId)),
          reason: 'answered questions come last',
        );
        expect(item.context['recit_id'], 'musa');
      }
    });

    test('no stars nor unlocking; mistakes go to the revision', () async {
      final round = await finish(await h.startQuickRound(), correct: false);

      expect(round.isCompleted, isTrue);
      expect(round.result?.stars, isNull);
      expect(round.result?.wrong, 3);
      expect(await h.progress.mancheResults(), isEmpty);
      for (final item in round.items) {
        expect(await h.progress.card(item.knowledgeKey), isNotNull);
      }
    });

    test('the question of the day is left out', () async {
      // Hud has 3 questions: without HD01, only two are left.
      final round = await h.startQuickRound(
        recitId: 'hud',
        excludeQuestionId: 'hud-HD01-v1',
      );
      expect(
        round.items.map((item) => item.questionId),
        unorderedEquals(['hud-HD02-v1', 'hud-HD03-v1']),
      );
    });

    test('a quick round in progress is resumed', () async {
      var round = await h.startQuickRound();
      round = (await h.answer(round, correct: true)).session;

      final again = await h.startQuickRound();

      expect(again.id, round.id);
      expect(again.position, 1);
    });

    test('the count comes from the regles pack', () async {
      expect((await h.rules.rules()).quickRoundQuestionCount, 3);
      expect(KnowledgeKey.recit('musa-MS01').value, 'recit:musa-MS01');
    });
  });

  group('story list', () {
    test('18 stories, 33 rounds, 99 stars to win', () async {
      final list = await LoadRecitsListUseCase(h.recits, h.progress)();

      expect(list.recits, hasLength(18));
      expect(list.mancheCount, 33);
      expect(list.maxStars, 99);
      expect(list.stars, 0);
      expect(list.inProgress, isNull);
      expect(list.recits.first.recit.character, 'Adam');
    });

    test('« En cours » follows the story played last', () async {
      await finish(await h.startManche('m-musa-1'));
      var list = await LoadRecitsListUseCase(h.recits, h.progress)();
      expect(list.inProgress?.recit.id, 'musa');
      expect(list.inProgress?.next.manche.id, 'm-musa-2');
      expect(list.stars, 3);

      h.now = h.now.add(const Duration(minutes: 5));
      await finish(await h.startManche('m-adam-1'));
      list = await LoadRecitsListUseCase(h.recits, h.progress)();
      // Adam has one round: finished, so no story in progress.
      expect(list.inProgress, isNull);
    });
  });
}
