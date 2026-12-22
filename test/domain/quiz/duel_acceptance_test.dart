// Acceptance tests of the duel (BRIEF-PHASE-6.md, section 8), on the real
// content. Make them pass by fixing the code, never by weakening one.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/domain/entities/quiz/devine_catalog.dart';
import 'package:wolof_quran/domain/entities/quiz/duel_match.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/question_pool.dart';

import '../../support/quiz/quiz_game_harness.dart';

const _rules = DuelRules();

Duration _ms(int ms) => Duration(milliseconds: ms);

void main() {
  late QuizGameHarness h;

  setUp(() async {
    h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates', 'devine'],
      enabledGames: {'duel'},
    );
  });
  tearDown(() => h.dispose());

  Future<DuelMatch> match({int count = 5}) async {
    final items = await h.duel.draw(theme: QuestionTheme.stories, count: count);
    return DuelMatch(items: items, rules: _rules)
      ..setReady(DuelPlayer.one)
      ..setReady(DuelPlayer.two);
  }

  int right(DuelMatch match) => match.item.correctIndex;
  int wrong(DuelMatch match) =>
      match.item.choices.indexWhere((c) => !c.correct);

  group('points', () {
    test('it starts when both are ready', () async {
      final items = await h.duel.draw(theme: QuestionTheme.stories, count: 5);
      final match = DuelMatch(items: items, rules: _rules)
        ..setReady(DuelPlayer.one)
        ..setReady(DuelPlayer.one);
      expect(match.phase, DuelPhase.ready);
      match.setReady(DuelPlayer.two);
      expect(match.phase, DuelPhase.question);
    });

    test('both right: 10 each, 5 more to the first touch, even when it is '
        'handled last', () async {
      final m = await match();
      m.answer(DuelPlayer.two, right(m), at: _ms(900));
      expect(m.phase, DuelPhase.question);
      m.answer(DuelPlayer.one, right(m), at: _ms(800));
      expect(m.phase, DuelPhase.result);
      expect(m.points(DuelPlayer.one), const DuelPoints(10, 5));
      expect(m.points(DuelPlayer.two), const DuelPoints(10, 0));
    });

    test('at the same instant, 5 more for both', () async {
      final m = await match();
      m.answer(DuelPlayer.one, right(m), at: _ms(800));
      m.answer(DuelPlayer.two, right(m), at: _ms(800));
      expect(m.score(DuelPlayer.one), 15);
      expect(m.score(DuelPlayer.two), 15);
    });

    test('alone to be right, first or second: 15', () async {
      for (final rightFirst in [true, false]) {
        final m = await match();
        m.answer(DuelPlayer.one, right(m), at: _ms(rightFirst ? 1 : 2));
        m.answer(DuelPlayer.two, wrong(m), at: _ms(rightFirst ? 2 : 1));
        expect(m.score(DuelPlayer.one), 15);
        expect(m.score(DuelPlayer.two), 0);
      }
    });

    test('nobody right, or the time runs out: nothing', () async {
      final m = await match();
      m.answer(DuelPlayer.one, wrong(m), at: _ms(1));
      m.answer(DuelPlayer.two, wrong(m), at: _ms(2));
      expect((m.score(DuelPlayer.one), m.score(DuelPlayer.two)), (0, 0));
      m.tick(_rules.resultTime);
      expect(m.number, 2);
      m.answer(DuelPlayer.two, right(m), at: _ms(3));
      m.tick(_rules.questionTime);
      expect(m.phase, DuelPhase.result);
      expect((m.score(DuelPlayer.one), m.score(DuelPlayer.two)), (0, 15));
      expect(m.choice(DuelPlayer.one), isNull);
    });

    test('an answer cannot be changed, nor given after the result', () async {
      final m = await match();
      m.answer(DuelPlayer.one, wrong(m), at: _ms(1));
      m.answer(DuelPlayer.one, right(m), at: _ms(2));
      m.answer(DuelPlayer.two, right(m), at: _ms(3));
      m.answer(DuelPlayer.one, right(m), at: _ms(4));
      expect(m.score(DuelPlayer.one), 0);
    });

    test('the end: winner, or a tie', () async {
      final won = await match();
      final tied = await match();
      while (won.phase != DuelPhase.finished) {
        won.answer(DuelPlayer.two, right(won), at: _ms(1));
        won.answer(DuelPlayer.one, wrong(won), at: _ms(2));
        won.tick(_rules.resultTime);
        tied.answer(DuelPlayer.two, right(tied), at: _ms(1));
        tied.answer(DuelPlayer.one, right(tied), at: _ms(1));
        tied.tick(_rules.resultTime);
      }
      expect(won.winner, DuelPlayer.two);
      expect(won.score(DuelPlayer.two), 75);
      expect(won.correct(DuelPlayer.two), 5);
      expect(tied.phase, DuelPhase.finished);
      expect(tied.winner, isNull);
    });
  });

  group('pause', () {
    test('during a question: the time stays, no answer is taken', () async {
      final m = await match();
      m.tick(const Duration(seconds: 12));
      m.pause();
      m.tick(const Duration(minutes: 3));
      m.answer(DuelPlayer.one, right(m), at: _ms(1));
      expect(m.choice(DuelPlayer.one), isNull);
      m.resume();
      expect(m.remaining, const Duration(seconds: 8));
      m.tick(const Duration(seconds: 8));
      expect(m.phase, DuelPhase.result);
    });

    test('during a result', () async {
      final m = await match();
      m.tick(_rules.questionTime);
      m.tick(const Duration(seconds: 1));
      m.pause();
      m.tick(const Duration(minutes: 3));
      expect((m.phase, m.paused, m.number), (DuelPhase.result, true, 1));
      m.resume();
      m.tick(const Duration(seconds: 3));
      expect((m.phase, m.number), (DuelPhase.question, 2));
      expect(m.remaining, _rules.questionTime);
    });
  });

  group('draw', () {
    test('no long story, no repetition, only the theme', () async {
      final stories = await h.duel.draw(
        theme: QuestionTheme.stories,
        count: 1000,
      );
      expect(stories, hasLength(132));
      expect(stories.every((i) => i.game == 'recits'), isTrue);
      final surahs = await h.duel.draw(
        theme: QuestionTheme.surahs,
        count: 1000,
      );
      // 303 facts, and a verse of 97 surahs.
      expect(surahs, hasLength(400));
      expect(surahs.map((i) => i.knowledgeKey).toSet(), hasLength(400));
    });

    String family(QuizItem item) => item.game == 'sourates'
        ? item.knowledgeKey.value.contains('num-')
              ? 'number'
              : 'meaning'
        : item.game;

    test('each family has its share', () async {
      for (final (theme, families) in [
        (QuestionTheme.mixed, {'recits', 'number', 'meaning', 'devine'}),
        (QuestionTheme.surahs, {'number', 'meaning', 'devine'}),
      ]) {
        for (final count in [5, 10]) {
          for (var i = 0; i < 20; i++) {
            final counts = <String, int>{};
            final surahs = <int>{};
            final items = await h.duel.draw(theme: theme, count: count);
            for (final item in items) {
              // No question gives the answer to another one.
              final surah = item.game == 'devine'
                  ? item.link.surah
                  : int.tryParse(item.context['surah'] ?? '');
              if (surah != null) expect(surahs.add(surah), isTrue);
              counts.update(family(item), (n) => n + 1, ifAbsent: () => 1);
            }
            expect(counts.keys.toSet(), families);
            final share = count ~/ families.length;
            expect(
              counts.values.every((n) => n == share || n == share + 1),
              isTrue,
              reason: '$counts',
            );
          }
        }
      }
    });

    test('a verse has one right surah among three, and never gives its '
        'name away', () async {
      final names = (await h.surahFacts.catalog())!.names;
      final excerpts = {
        for (final e in (await h.devine.catalog()).excerpts) e.id: e,
      };
      final asked = <String>{};
      for (var i = 0; i < 10; i++) {
        final items = await h.duel.draw(
          theme: QuestionTheme.surahs,
          count: 1000,
        );
        for (final item in items.where((i) => i.game == 'devine')) {
          final excerpt = excerpts[item.questionId]!;
          final text = normalizeArabic(devineExcerptText(excerpt));
          final surah = item.link.surah;
          expect(item.question, 'De quelle sourate vient cet extrait ?');
          expect(item.choices.map((c) => c.text).toSet(), hasLength(3));
          expect(item.choices.where((c) => c.correct), hasLength(1));
          expect(item.correctChoice.text, names[surah]);
          expect(isReadableDevineExcerpt(excerpt), isTrue);
          expect(excerpt.level, isNot('difficile'));
          expect(text.length, lessThanOrEqualTo(100));
          for (final choice in item.choices.where((c) => !c.correct)) {
            final other = names.entries
                .firstWhere((e) => e.value == choice.text)
                .key;
            final whole = normalizeArabic(
              [
                for (var a = 1; a <= quran.getVerseCount(other); a++)
                  quran.getVerse(other, a),
              ].join(' '),
            );
            expect(whole.contains(text), isFalse, reason: excerpt.id);
          }
          asked.add(excerpt.id);
        }
      }
      expect(asked.length, greaterThan(120));
    });

    test('a rematch asks other questions while there are some', () async {
      final seen = <KnowledgeKey>{};
      for (var i = 0; i < 13; i++) {
        final items = await h.duel.draw(
          theme: QuestionTheme.stories,
          count: 10,
          seen: seen,
        );
        expect(items.where((i) => seen.contains(i.knowledgeKey)), isEmpty);
        seen.addAll(items.map((i) => i.knowledgeKey));
      }
      expect(
        await h.duel.draw(theme: QuestionTheme.stories, count: 10, seen: seen),
        hasLength(10),
      );
    });
  });

  test('a finished duel counts the day once and touches nothing of the '
      'progress', () async {
    final db = h.database.db;
    const progress = [
      QuizSchema.sessions,
      QuizSchema.answers,
      QuizSchema.reviewCards,
    ];
    await h.answer(await h.startManche('m-musa-1'), correct: false);
    final before = [for (final table in progress) await db.query(table)];
    h.nextDay();

    final m = await match();
    final random = Random(5);
    while (m.phase != DuelPhase.finished) {
      m.answer(DuelPlayer.one, random.nextInt(3), at: _ms(1));
      m.answer(DuelPlayer.two, random.nextInt(3), at: _ms(2));
      m.tick(_rules.resultTime);
    }
    await h.duel.save(id: 'd', theme: QuestionTheme.stories, match: m);
    await h.duel.save(id: 'd', theme: QuestionTheme.stories, match: m);

    expect([for (final table in progress) await db.query(table)], before);
    final row = (await db.query(QuizSchema.duels)).single;
    expect(row['local_date'], '2026-12-15');
    expect(row['theme'], 'recits');
    expect(row['question_count'], 5);
    expect(row['score_1'], m.score(DuelPlayer.one));
    expect(row['correct_2'], m.correct(DuelPlayer.two));
    final day = (await db.query(
      QuizSchema.dailyActivity,
      where: 'local_date = ?',
      whereArgs: ['2026-12-15'],
    )).single;
    expect((day['duels'], day['quiz_answers']), (1, 0));
    final practice = await h.services.practiceSummary();
    expect((practice.todayDone, practice.currentStreak), (true, 2));
    expect(await h.progress.inProgressSessions(QuizSessionKind.challenge), []);
  });

  test('an unfinished duel cannot be saved', () async {
    final m = await match();
    await expectLater(
      h.duel.save(id: 'd', theme: QuestionTheme.stories, match: m),
      throwsStateError,
    );
    expect(await h.database.db.query(QuizSchema.duels), isEmpty);
  });
}
