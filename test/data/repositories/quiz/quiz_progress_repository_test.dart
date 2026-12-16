import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/answer_outcome.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';

import '../../../support/quiz/quiz_game_harness.dart';

const _monday = LocalDate(2026, 12, 14);
const _tuesday = LocalDate(2026, 12, 15);

void main() {
  late QuizGameHarness h;

  setUp(() async => h = await QuizGameHarness.create());
  tearDown(() => h.dispose());

  group('starting a round', () {
    test('questions in file order, choices shuffled and frozen', () async {
      final session = await h.startManche('m-musa-1');

      expect(session.items.map((i) => i.knowledgeKey.value), [
        'recit:musa-MS01',
        'recit:musa-MS02',
        'recit:musa-MS03',
        'recit:musa-MS04',
      ]);
      expect(session.items.every((i) => i.questionId.endsWith('-v1')), isTrue);
      expect(
        session.items.every((i) => i.context['recit_id'] == 'musa'),
        isTrue,
      );
      // Shuffled: the right answer is not always first any more.
      expect(
        session.items.map((i) => i.correctIndex).toSet().length,
        greaterThan(1),
      );
      expect(session.rules.reviewStepsDays, [1, 3, 7, 21]);

      final reloaded = await h.progress.session(session.id);
      expect(reloaded, session);
    });

    test('« Jouer la manche » resumes the game in progress', () async {
      final first = await h.startManche('m-musa-1');
      await h.answer(first, correct: true);

      final again = await h.startManche('m-musa-1');

      expect(again.id, first.id);
      expect(again.position, 1);
    });
  });

  group('recording an answer', () {
    test('a second identical call changes nothing', () async {
      final session = await h.startManche('m-musa-1');
      final entry = session.current!;
      final wrong = session.items[0].choices.indexWhere((c) => !c.correct);

      final first = await h.record(
        sessionId: session.id,
        entry: entry,
        chosenIndex: wrong,
      );
      final second = await h.record(
        sessionId: session.id,
        entry: entry,
        chosenIndex: wrong,
      );

      expect(first.alreadyRecorded, isFalse);
      expect(second.alreadyRecorded, isTrue);
      expect(second.outcome, AnswerOutcome.wrong);
      expect(await h.database.db.query(QuizSchema.answers), hasLength(1));
      expect(await h.progress.answersOn(_monday), 1);
      final card = await h.progress.card(KnowledgeKey.recit('musa-MS01'));
      expect(card!.lapses, 1);
      expect(second.session.position, 1);
    });

    test(
      'a mistake creates a card due tomorrow; a right answer none',
      () async {
        final session = await h.startManche('m-musa-1');

        final wrong = await h.answer(session, correct: false);
        final right = await h.answer(wrong.session, correct: true);

        expect(wrong.card!.dueDate, _tuesday);
        expect(right.outcome, AnswerOutcome.alone);
        expect(right.card, isNull);
        expect(await h.progress.dueCards(_tuesday), hasLength(1));
        expect(await h.progress.dueCards(_monday), isEmpty);
        expect(await h.progress.nextDueDate(), _tuesday);
      },
    );

    test('a help used before closing the app still counts', () async {
      final session = await h.startManche('m-musa-1');
      await h.saveHelp(session.id, const HelpUsage(verseShown: true));

      // The app is closed, then the round is resumed.
      final resumed = await h.startManche('m-musa-1');
      expect(resumed.pendingHelp, const HelpUsage(verseShown: true));
      final result = await h.answer(resumed, correct: true);

      expect(result.outcome, AnswerOutcome.withHelp);
      expect(result.session.pendingHelp, HelpUsage.none);
      expect(result.session.answers.single.help.verseShown, isTrue);
    });

    test(
      'closing right after the answer: the question is not asked again',
      () async {
        final session = await h.startManche('m-musa-1');
        await h.answer(session, correct: true);

        final resumed = await h.startManche('m-musa-1');

        expect(resumed.current, const QueueEntry(1));
        expect(resumed.firstOutcomes, [AnswerOutcome.alone, null, null, null]);
      },
    );

    test('a turn that is not the current one is refused', () async {
      final session = await h.startManche('m-musa-1');

      await expectLater(
        h.record(
          sessionId: session.id,
          entry: const QueueEntry(2),
          chosenIndex: 0,
        ),
        throwsStateError,
      );
    });

    test('a round across midnight counts each answer on its day', () async {
      h.now = DateTime(2026, 12, 14, 23, 59);
      final session = await h.startManche('m-musa-1');
      final first = await h.answer(session, correct: true);
      h.now = DateTime(2026, 12, 15, 0, 1);
      final second = await h.answer(first.session, correct: true);

      expect(second.session.answers.map((a) => a.localDate), [
        _monday,
        _tuesday,
      ]);
      expect(await h.progress.answersOn(_monday), 1);
      expect(await h.progress.answersOn(_tuesday), 1);
    });
  });

  group('finishing a round', () {
    Future<QuizSession> play(String mancheId, List<String> outcomes) async {
      var session = await h.startManche(mancheId);
      for (final outcome in outcomes) {
        if (outcome == 'help') {
          await h.saveHelp(session.id, const HelpUsage(removedChoice: 0));
          session = (await h.progress.session(session.id))!;
        }
        session = (await h.answer(
          session,
          correct: outcome != 'wrong',
        )).session;
      }
      return session;
    }

    test('the last answer ends the game with its stars, in one go', () async {
      final session = await play('m-musa-1', [
        'alone',
        'help',
        'alone',
        'alone',
      ]);

      expect(session.isCompleted, isTrue);
      expect(
        session.result,
        const QuizSessionResult(stars: 2, alone: 3, withHelp: 1, wrong: 0),
      );
      final results = await h.progress.mancheResults();
      expect(results['m-musa-1']!.bestStars, 2);
      expect(results['m-musa-1']!.recitId, 'musa');
      // Reloading after a crash during the summary loses nothing.
      expect((await h.progress.session(session.id))!.result!.stars, 2);
    });

    test('replaying keeps the best mark', () async {
      await play('m-musa-1', ['alone', 'alone', 'alone', 'alone']);
      final replay = await play('m-musa-1', [
        'wrong',
        'alone',
        'alone',
        'alone',
      ]);

      expect(replay.result!.stars, 1);
      final result = (await h.progress.mancheResults())['m-musa-1']!;
      expect(result.bestStars, 3);
      expect(result.lastStars, 1);
      expect(result.completedCount, 2);
    });

    test('a new game starts after a finished one', () async {
      final finished = await play('m-musa-1', [
        'alone',
        'alone',
        'alone',
        'alone',
      ]);

      final next = await h.startManche('m-musa-1');

      expect(next.id, isNot(finished.id));
      expect(next.position, 0);
    });
  });

  group('revision', () {
    Future<void> missOnMonday() async {
      // Round 3: misses MS10 and MS13.
      var session = await h.startManche('m-musa-3');
      for (final correct in [false, true, true, false]) {
        session = (await h.answer(session, correct: correct)).session;
      }
    }

    test('nothing due: no revision', () async {
      expect(await h.startRevision(), isNull);
      await missOnMonday();
      expect(await h.startRevision(), isNull); // due on Tuesday only
    });

    test('Tuesday: v2 « Formulée autrement », musa-MS13 in v1', () async {
      await missOnMonday();
      h.nextDay();

      final revision = (await h.startRevision())!;

      expect(revision.kind, QuizSessionKind.revision);
      expect(revision.items.map((i) => i.questionId), [
        'musa-MS10-v2',
        'musa-MS13-v1',
      ]);
      expect(revision.items.map((i) => i.reformulated), [true, false]);
      expect(revision.items.map((i) => i.knowledgeKey.value), [
        'recit:musa-MS10',
        'recit:musa-MS13',
      ]);
    });

    test('a mistake comes back once later in the same revision', () async {
      await missOnMonday();
      h.nextDay();
      var revision = (await h.startRevision())!;

      final wrong = await h.answer(revision, correct: false);
      expect(wrong.session.queue, const [
        QueueEntry(0),
        QueueEntry(1),
        QueueEntry(0, 2),
      ]);
      expect(wrong.card!.dueDate, const LocalDate(2026, 12, 16));

      revision = (await h.answer(wrong.session, correct: true)).session;
      // The retry is wrong again: recorded, card unchanged, no new retry.
      final retry = await h.answer(revision, correct: false);

      expect(retry.session.isCompleted, isTrue);
      expect(retry.session.queue, hasLength(3));
      expect(retry.session.answers.last.attempt, 2);
      final card = await h.progress.card(KnowledgeKey.recit('musa-MS10'));
      expect(card!.dueDate, const LocalDate(2026, 12, 16));
      expect(card.lapses, 2);
      expect(
        retry.session.result,
        const QuizSessionResult(stars: null, alone: 1, withHelp: 0, wrong: 1),
      );
    });

    test('the two wordings of a fact share one card', () async {
      await missOnMonday();
      h.nextDay();
      final revision = (await h.startRevision())!;

      final result = await h.answer(revision, correct: true);

      // musa-MS10-v2 moved the card created by musa-MS10-v1.
      expect(result.card!.key, KnowledgeKey.recit('musa-MS10'));
      expect(result.card!.stepIndex, 1);
      expect(result.card!.dueDate, const LocalDate(2026, 12, 18));
      expect(result.card!.lastQuestionId, 'musa-MS10-v2');
      final rows = await h.database.db.query(QuizSchema.reviewCards);
      expect(rows, hasLength(2));
    });

    test('clear erases the quiz progress, keeps the days of practice', () async {
      await missOnMonday();
      final answers = await h.progress.answersOn(_monday);

      await h.progress.clear();

      expect(await h.progress.mancheResults(), isEmpty);
      expect(await h.progress.nextDueDate(), isNull);
      expect(await h.progress.answeredKnowledgeKeys(), isEmpty);
      expect(await h.progress.answersOn(_monday), answers);
    });
  });
}
