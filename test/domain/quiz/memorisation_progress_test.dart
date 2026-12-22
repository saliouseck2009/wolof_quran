import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/domain/entities/quiz/memorisation.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_features.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/memorisation_usecases.dart';

import '../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness h;
  const juz30 = MemoZone(MemoZoneKind.juz, [30]);

  setUp(() async {
    h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates', 'memorisation'],
      enabledGames: {'memorisation'},
    );
  });
  tearDown(() => h.dispose());

  Future<QuizSession> start([
    MemoZone zone = juz30,
    int count = 10,
    bool traps = false,
  ]) => h.memorisation.start(zone: zone, count: count, traps: traps);

  /// Answers the rest of [session]; [wrong] picks the turns to miss.
  Future<QuizSession> play(
    QuizSession session, {
    bool Function(int position)? wrong,
  }) async {
    var current = session;
    while (current.current != null) {
      final miss = wrong?.call(current.position) ?? false;
      current = (await h.answer(current, correct: !miss)).session;
    }
    return current;
  }

  test('the rules give the sizes, the game its packs', () async {
    final rules = await h.rules.rules();
    expect(rules.memorisationQuestionCounts, [10, 20, 40]);
    expect(QuizFeatures(rules).isAvailable(QuizFeature.memorisation), isTrue);
  });

  test('a series is frozen and resumed where it was', () async {
    final session = await start(juz30, 20);
    expect(session.items, hasLength(20));
    await h.answer(session, correct: true);
    final resumed = (await h.memorisation.start.resume())!;
    expect(resumed.id, session.id);
    expect(resumed.position, 1);
    expect(resumed.items, session.items);
    expect(MemoGame.of(resumed).zone, juz30);
  });

  test('one game at a time: a new one gives up the other', () async {
    final first = await start();
    await h.answer(first, correct: true);
    final second = await start(const MemoZone(MemoZoneKind.juz, [29]));
    expect((await h.memorisation.start.resume())!.id, second.id);
    expect(
      (await h.progress.session(first.id))!.status,
      QuizSessionStatus.abandoned,
    );
    // The answer given stays.
    expect((await h.memorisation.load())!.lastAnswers, hasLength(1));
  });

  test('Al-Ikhlas: a series of 3, not of 10', () async {
    final session = await start(const MemoZone(MemoZoneKind.surah, [112]));
    expect(session.items, hasLength(3));
    expect(session.items.every((i) => i.context['format'] == 'suite'), isTrue);
    expect({for (final item in session.items) item.knowledgeKey}, hasLength(3));
  });

  test('success: the last answer to each verse, with the gap', () async {
    const ikhlas = MemoZone(MemoZoneKind.surah, [112]);
    await play(await start(ikhlas), wrong: (i) => i < 2);
    var overview = (await h.memorisation.load())!;
    expect(overview.success(ikhlas), const MemoSuccess(right: 1, seen: 3));
    expect(overview.success(ikhlas).percent, 33);
    expect(overview.worked(MemoZoneKind.juz), {30});
    expect(overview.worked(MemoZoneKind.surah), {112});

    final again = await start(ikhlas);
    expect(MemoGame.of(again).before.percent, 33);
    await play(again);
    overview = (await h.memorisation.load())!;
    expect(overview.success(ikhlas).percent, 100);
    expect(overview.success(const MemoZone(MemoZoneKind.juz, [1])).seen, 0);
  });

  test('a mistake comes back the next day: same verse, same choices', () async {
    final session = await start(juz30, 10, true);
    await play(session, wrong: (i) => i < 4);
    expect(await h.startRevision(), isNull);
    h.nextDay();
    final revision = (await h.startRevision())!;
    expect(revision.items, hasLength(4));
    for (final item in revision.items) {
      final before = session.items.singleWhere(
        (i) => i.knowledgeKey == item.knowledgeKey,
      );
      expect(item.questionId, before.questionId);
      expect(item.question, before.question);
      expect(item.correctChoice, before.correctChoice);
      expect(
        {for (final c in item.choices) c.text},
        {for (final c in before.choices) c.text},
      );
      expect(
        item.context['revision_lead'],
        endsWith(quran.getVerse(item.link.surah, item.link.ayah)),
      );
    }
    await play(revision);
  });

  test('the retry of a revision is not a success', () async {
    const ikhlas = MemoZone(MemoZoneKind.surah, [112]);
    await play(await start(ikhlas), wrong: (_) => true);
    h.nextDay();
    final revision = (await h.startRevision())!;
    await play(revision, wrong: (i) => i < 3);
    expect((await h.memorisation.load())!.success(ikhlas).right, 0);
  });

  test('a card without its choices is still asked', () async {
    await play(
      await start(const MemoZone(MemoZoneKind.surah, [112])),
      wrong: (_) => true,
    );
    await h.database.db.update('quiz_review_cards', {'last_question_id': null});
    h.nextDay();
    expect((await h.startRevision())!.items, hasLength(3));
  });

  test(
    'the report: by surah, mistakes, verses taken for one another',
    () async {
      final catalog = (await h.memorisationRepository.catalog())!;
      // Until a mistake on a look-alike: the draw is seeded, so it is stable.
      MemoReport? found;
      for (var i = 0; i < 6 && found == null; i++) {
        var session = await start(juz30, 40, true);
        while (session.current != null) {
          final item = session.items[session.current!.itemIndex];
          session = (await h.answer(
            session,
            correct: item.context['look_alikes'] != 'true',
          )).session;
        }
        final report = MemoReport.of(session, catalog);
        expect(
          report.bySurah.values.fold(0, (sum, v) => sum + v.$2),
          session.items.length,
        );
        expect(
          report.bySurah.values.fold(0, (sum, v) => sum + v.$1),
          session.correctAnswers,
        );
        expect(report.mistakes, session.items.length - session.correctAnswers);
        if (report.confusions.isNotEmpty) found = report;
      }
      expect(found!.confusions.length, lessThanOrEqualTo(3));
      for (final (right, chosen) in found.confusions) {
        expect(
          catalog.lookAlike(catalog.indexOf(right)!, catalog.indexOf(chosen)!),
          isTrue,
        );
      }
    },
  );

  test('memorisation verses are not « découverts » of the tests', () async {
    await play(await start());
    expect(await h.surahTestRepository.discoveredVerses(), isEmpty);
  });

  test('« Recommencer à zéro » erases the memorisation', () async {
    await play(await start());
    await h.progress.clear();
    final overview = (await h.memorisation.load())!;
    expect(overview.lastAnswers, isEmpty);
    expect(overview.last, isNull);
  });
}
