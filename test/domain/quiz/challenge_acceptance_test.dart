// Acceptance tests of the challenge (BRIEF-PHASE-6.md, section 8), on the
// real content. Make them pass by fixing the code, never by weakening one.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/challenge_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/collection_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/question_pool.dart';

import '../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness h;

  setUp(() async {
    h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates'],
      enabledGames: {'defi', 'collection'},
    );
  });
  tearDown(() => h.dispose());

  Future<QuizSession> start({
    ChallengeMode mode = ChallengeMode.lives,
    QuestionTheme theme = QuestionTheme.mixed,
    bool timer = false,
  }) => h.challenge.start(mode: mode, theme: theme, timer: timer);

  /// Answers the turn on screen; null lets the time run out.
  Future<QuizSession> answer(QuizSession session, bool? right) async {
    final entry = session.current!;
    final item = session.items[entry.itemIndex];
    return (await h.challenge.record(
      sessionId: session.id,
      entry: entry,
      chosenIndex: right == null
          ? null
          : right
          ? item.correctIndex
          : item.choices.indexWhere((c) => !c.correct),
    )).session;
  }

  Future<QuizSession> play(QuizSession session, List<bool?> answers) async {
    var current = session;
    for (final right in answers) {
      current = await answer(current, right);
    }
    return current;
  }

  Future<int?> record([ChallengeMode mode = ChallengeMode.lives]) async =>
      (await h.challenge.load())!.records[mode];

  group('draw', () {
    late QuestionPool pool;
    setUp(() async {
      pool = QuestionPool.of(
        await h.recits.catalog(),
        (await h.surahFacts.catalog())!,
      );
    });

    test('443 things to know: 140 of the stories, 303 of the surahs, none '
        'twice', () {
      final stories = pool.questions.where(
        (q) => q.theme == QuestionTheme.stories,
      );
      expect(stories, hasLength(140));
      expect(pool.questions, hasLength(443));
      expect(pool.questions.map((q) => q.key).toSet(), hasLength(443));
      // The same question under two ids would come back twice.
      final random = Random(1);
      final asked = [
        for (final q in pool.questions) q.build(random).question.toLowerCase(),
      ];
      expect(asked.toSet(), hasLength(asked.length));
    });

    test('1 000 games: no repetition, ten easy questions first, as many '
        'stories as surahs', () {
      for (var seed = 0; seed < 1000; seed++) {
        final drawn = pool.draw(
          theme: QuestionTheme.mixed,
          count: 30,
          easyFirst: 10,
          random: Random(seed),
        );
        expect(drawn.map((q) => q.key).toSet(), hasLength(30));
        expect(drawn.take(10).every((q) => q.level == 1), isTrue);
        expect(
          drawn.where((q) => q.theme == QuestionTheme.stories),
          hasLength(15),
        );
      }
    });

    test('a theme only draws from its questions', () {
      for (final theme in [QuestionTheme.stories, QuestionTheme.surahs]) {
        final drawn = pool.draw(theme: theme, count: 100, random: Random(2));
        expect(drawn.every((q) => q.theme == theme), isTrue);
      }
    });

    test('the questions of the last game come last', () {
      final last = pool
          .draw(theme: QuestionTheme.stories, count: 100, random: Random(3))
          .map((q) => q.key)
          .toSet();
      final next = pool.draw(
        theme: QuestionTheme.stories,
        count: 41,
        last: last,
        random: Random(4),
      );
      expect(next.take(40).where((q) => last.contains(q.key)), isEmpty);
      expect(last, contains(next.last.key));
    });
  });

  group('game', () {
    test('the third mistake ends it, right answers do not', () async {
      var session = await play(await start(), [true, false, true, false, true]);
      expect(session.isCompleted, isFalse);
      session = await answer(session, false);
      expect(session.isCompleted, isTrue);
      expect(ChallengeGame.of(session).score, 3);
      expect(session.queue, hasLength(6));
      expect(await record(), 3);
    });

    test(
      'flawless: the first mistake ends it, its record is its own',
      () async {
        final session = await play(await start(mode: ChallengeMode.flawless), [
          true,
          false,
        ]);
        expect(session.isCompleted, isTrue);
        expect(await record(ChallengeMode.flawless), 1);
        expect(await record(), isNull);
      },
    );

    test('the time running out costs a life and makes a card', () async {
      final session = await start(timer: true);
      final key = session.items.first.knowledgeKey;
      final after = await answer(session, null);
      expect(ChallengeGame.of(after).livesLeft, 2);
      expect((await h.progress.card(key))!.dueDate.toIso(), '2026-12-15');
      expect(after.answers.single.chosenIndex, -1);
    });

    test('the record only changes when beaten', () async {
      const over = [false, false, false];
      await play(await start(), [true, true, ...over]);
      expect(ChallengeGame.of(await start()).record, 2);
      await h.challenge.finish((await _open(h)).id);
      final same = await play(await start(), [true, true, ...over]);
      expect(ChallengeGame.of(same).isNewRecord, isFalse);
      final better = await play(await start(), [true, true, true, ...over]);
      expect(ChallengeGame.of(better).isNewRecord, isTrue);
      expect(await record(), 3);
      final none = await play(await start(mode: ChallengeMode.flawless), [
        false,
      ]);
      expect(ChallengeGame.of(none).isNewRecord, isFalse);
    });

    test('more than thirty questions: a new batch, none twice, the position '
        'kept', () async {
      var session = await start(theme: QuestionTheme.stories);
      session = await play(session, List.filled(70, true));
      expect(session.position, 70);
      expect(session.items.length, 90);
      expect(
        session.items.map((i) => i.knowledgeKey).toSet(),
        hasLength(session.items.length),
      );
    });

    test('every question played ends the game', () async {
      var session = await start(theme: QuestionTheme.stories);
      session = await play(session, List.filled(140, true));
      expect(session.isCompleted, isTrue);
      expect(await record(), 140);
    }, timeout: const Timeout(Duration(minutes: 1)));
  });

  group('leaving', () {
    test('stopping keeps the score, record included', () async {
      final session = await play(await start(), [true, true, false, true]);
      final ended = (await h.challenge.finish(session.id))!;
      expect(ended.isCompleted, isTrue);
      expect(ended.queue, hasLength(4));
      expect(await record(), 3);
    });

    test('stopping before any answer leaves no trace', () async {
      final session = await start();
      final ended = (await h.challenge.finish(session.id))!;
      expect(ended.status, QuizSessionStatus.abandoned);
      expect(await record(), isNull);
    });

    test('a game left open by a closed app ends with its score', () async {
      final left = await play(await start(), [true, true]);
      await h.challenge.finish.open();
      expect((await h.progress.session(left.id))!.isCompleted, isTrue);
      expect(await record(), 2);
      expect((await start()).id, isNot(left.id));
    });

    test('starting again never resumes', () async {
      final left = await play(await start(), [true]);
      final next = await start(theme: QuestionTheme.surahs);
      expect(next.id, isNot(left.id));
      expect(next.position, 0);
      expect(await record(), 1);
    });
  });

  group('revision and collection', () {
    test(
      'the 12 general facts can be revised, with the same question',
      () async {
        final facts = (await h.surahFacts.catalog())!.general;
        expect(facts, hasLength(12));
        for (final fact in facts) {
          await h.database.db.insert(QuizSchema.reviewCards, {
            'knowledge_key': fact.key.value,
            'game': 'sourates',
            'step_index': 0,
            'due_date': '2026-12-14',
            'last_question_id': fact.id,
            'created_at': 0,
            'updated_at': 0,
          });
        }
        final revision = (await h.startRevision())!;
        expect(revision.items.map((i) => i.questionId).toSet(), {
          for (final fact in facts) fact.id,
        });
        expect(revision.items.every((i) => !i.reformulated), isTrue);
      },
    );

    test('a mistake comes back the next day', () async {
      final session = await start();
      final key = session.items.first.knowledgeKey;
      await play(session, [false, false, false]);
      h.nextDay();
      final revision = (await h.startRevision())!;
      expect(revision.items.map((i) => i.knowledgeKey), contains(key));
      expect(revision.items, hasLength(3));
    });

    // N2 of PROPOSITION-MAITRISE-SOURATE.md: it used to find a fact of the
    // surah.
    test('a right answer marks its surah as met; it wins none', () async {
      var session = await start(theme: QuestionTheme.surahs);
      final met = <int>{};
      for (var i = 0; i < 200; i++) {
        final item = session.items[session.current!.itemIndex];
        if (item.context.containsKey('surah')) met.add(surahFactOf(item).$1);
        session = await answer(session, true);
      }
      final collection = (await h.collection())!;
      expect(met, isNotEmpty);
      expect({
        for (final surah in collection.surahs)
          if (surah.state != SurahCollectionState.toDiscover) surah.surah,
      }, met);
      expect(collection.completedCount, 0);
      expect(collection.surahs.every((s) => s.stepsDone == 0), isTrue);
    });
  });
}

Future<QuizSession> _open(QuizGameHarness h) async =>
    (await h.progress.inProgressSessions(QuizSessionKind.challenge)).single;
