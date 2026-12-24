// The mastery path on a real database: what each answer records, the medal,
// the checks of the following months (PROPOSITION-MAITRISE-SOURATE.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_progress_local_data_source.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_progress_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/mastery.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/mastery_usecases.dart';

import '../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness h;

  setUp(() async {
    h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve'],
    );
  });
  tearDown(() => h.dispose());

  int ayahOf(QuizSession session) =>
      session.items[session.current!.itemIndex].link.ayah;

  Future<QuizSession> answer(QuizSession session, {bool right = true}) async =>
      (await h.answer(
        session,
        correct: right,
        recorder: h.recordMastery,
      )).session;

  /// Plays to the end; [right] says how to answer.
  Future<QuizSession> play(
    QuizSession? started, {
    bool Function(int ayah)? right,
  }) async {
    var session = started!;
    while (session.current != null) {
      session = await answer(
        session,
        right: right?.call(ayahOf(session)) ?? true,
      );
    }
    return session;
  }

  Future<MasteryStep> discover(int surah, [int step = 0]) async {
    final found = (await h.loadMastery(surah)).steps[step].step;
    await h.masteryRepository.discover([
      for (final ayah in found.verses) KnowledgeKey.verse(surah, ayah),
    ]);
    return found;
  }

  /// Learns a whole surah in one day.
  Future<void> learn(int surah) async {
    for (var i = 0; i < (await h.loadMastery(surah)).steps.length; i++) {
      await play(await h.startMastery.practice(await discover(surah, i)));
    }
  }

  test('An-Nas in two days: its medal comes with the last verse', () async {
    var nas = await h.loadMastery(114);
    expect((nas.name, nas.total, nas.started), ('An-Nas', 6, false));
    expect(nas.next, MasteryNextKind.discover);

    final step = await discover(114);
    nas = await h.loadMastery(114);
    expect((nas.next, nas.started), (MasteryNextKind.practise, true));

    var practice = (await h.startMastery.practice(step))!;
    expect(practice.queue, hasLength(6));
    practice = await play(practice);
    expect(practice.answers, hasLength(12));
    expect(practice.isCompleted, isTrue);
    nas = await h.loadMastery(114);
    expect((nas.learned, nas.confirmed), (6, 0));
    expect(nas.next, MasteryNextKind.comeBack);
    // Nothing to win on the same day.
    expect(await h.startMastery.confirm(114), isNull);
    expect(await h.startMastery.practice(step), isNull);

    h.nextDay();
    nas = await h.loadMastery(114);
    expect((nas.next, nas.toConfirm), (MasteryNextKind.confirm, 6));
    var session = (await h.startMastery.confirm(114))!;
    expect(session.items, hasLength(6));
    for (var i = 0; i < 6; i++) {
      expect(await h.masteryRepository.medals(), isEmpty, reason: '$i');
      session = await answer(session);
    }
    // Read back from the database: the app closed here keeps the medal.
    expect((await h.masteryRepository.medals()).keys, [114]);
    nas = await h.loadMastery(114);
    expect((nas.confirmed, nas.next), (6, MasteryNextKind.done));
    expect(nas.steps.single.stage, MasteryStepStage.confirmed);
  });

  test('each verse is asked both ways, one after the other, and the last '
      'one does not end the game too soon', () async {
    final session = await play(
      await h.startMastery.practice(await discover(108)),
    );
    final asked = <int, String>{};
    for (final answer in session.answers) {
      final item = session.items[answer.itemIndex];
      asked[item.link.ayah] =
          '${asked[item.link.ayah] ?? ''}${item.context['format']}';
    }
    expect(asked, {1: 'AB', 2: 'AB', 3: 'AB'});
  });

  test('a mistake: the verse comes back later with other choices, and its '
      'count starts again', () async {
    var session = (await h.startMastery.practice(await discover(67)))!;
    final missed = session.items.first;
    session = await answer(session, right: false);
    expect(session.queue, hasLength(8));
    final again = session.items.last;
    expect(again.link, missed.link);
    expect(again.context['format'], 'A');
    expect(
      again.context['refs']!.split(',').toSet(),
      isNot(missed.context['refs']!.split(',').toSet()),
    );
    // Right at first, then wrong the other way: both ways again.
    session = await play(session);
    final state = (await h.masteryRepository.verses(67))[missed.link.ayah]!;
    expect(state.state.isLearned, isTrue);
    expect(state.state.lapses, 1);
    // Nothing goes to the general revision.
    expect(await h.database.db.query(QuizSchema.reviewCards), isEmpty);
  });

  test('a verse missed on the second day costs that verse only', () async {
    await learn(114);
    h.nextDay();
    await play(await h.startMastery.confirm(114), right: (ayah) => ayah != 3);
    var nas = await h.loadMastery(114);
    expect((nas.confirmed, nas.learned, nas.medalAt), (5, 5, null));
    // Already shown: straight to the exercise, with that verse alone.
    expect(nas.next, MasteryNextKind.practise);
    final again = (await h.startMastery.practice(nas.openStep!.step))!;
    expect(again.items.single.link.ayah, 3);
    await play(again);
    expect((await h.loadMastery(114)).next, MasteryNextKind.comeBack);
    expect(await h.startMastery.confirm(114), isNull);

    h.nextDay();
    final last = (await h.startMastery.confirm(114))!;
    expect(last.items.single.link.ayah, 3);
    await play(last);
    nas = await h.loadMastery(114);
    expect(nas.medalAt, isNotNull);
  });

  test('closed in the middle: the same game, the same question', () async {
    final step = await discover(67);
    var session = (await h.startMastery.practice(step))!;
    session = await answer(session);
    session = await answer(session, right: false);

    final reopened = QuizProgressRepositoryImpl(
      QuizProgressLocalDataSource(() async => h.database.db),
      h.clock,
    );
    final found = await reopened.inProgress(
      QuizSessionKind.masteryPractice,
      StartMasteryUseCase.stepRef(step),
    );
    expect(found, session);
    expect(found!.queue, hasLength(9));
    expect((await h.loadMastery(67)).steps.first.inProgress, isTrue);
    expect((await h.startMastery.practice(step))!.id, session.id);
  });

  test('the same answer sent twice counts once', () async {
    final session = (await h.startMastery.practice(await discover(114)))!;
    final first = await answer(session);
    final second = await h.answer(
      session,
      correct: true,
      recorder: h.recordMastery,
    );
    expect(second.alreadyRecorded, isTrue);
    expect(second.session, first);
    expect(first.queue, hasLength(7));
  });

  test('a surah of several steps: no medal before the last verse, in any '
      'order of the steps', () async {
    final steps = (await h.loadMastery(93)).steps;
    expect(steps, hasLength(2));
    await play(await h.startMastery.practice(await discover(93, 1)));
    h.nextDay();
    await play(await h.startMastery.confirm(93));
    var duha = await h.loadMastery(93);
    expect(duha.medalAt, isNull);
    expect(duha.steps.map((s) => s.stage), [
      MasteryStepStage.toDiscover,
      MasteryStepStage.confirmed,
    ]);
    await play(await h.startMastery.practice(await discover(93, 0)));
    h.nextDay();
    await play(await h.startMastery.confirm(93));
    duha = await h.loadMastery(93);
    expect(duha.medalAt, isNotNull);
  });

  test('a long surah is confirmed twenty verses at a time', () async {
    await learn(67);
    h.nextDay();
    final first = (await h.startMastery.confirm(67))!;
    expect(first.items, hasLength(20));
    await play(first);
    expect((await h.loadMastery(67)).medalAt, isNull);
    final second = (await h.startMastery.confirm(67))!;
    expect(second.items, hasLength(10));
    await play(second);
    expect((await h.loadMastery(67)).medalAt, isNotNull);
  });

  test('one month later: a few verses come back, and a mistake never takes '
      'the medal back', () async {
    await learn(114);
    h.nextDay();
    await play(await h.startMastery.confirm(114));
    final earned = (await h.loadMastery(114)).medalAt;

    h.nextDay(29);
    expect((await h.loadMastery(114)).next, MasteryNextKind.done);
    expect(await h.startMastery.check(114), isNull);
    h.nextDay();
    expect((await h.loadMastery(114)).toCheck, 6);
    await play(await h.startMastery.check(114), right: (ayah) => ayah != 2);
    var nas = await h.loadMastery(114);
    expect(nas.needsRefresh, isTrue);
    expect((nas.confirmed, nas.medalAt), (6, earned));
    expect(nas.toCheck, 0);

    h.nextDay();
    final again = (await h.startMastery.check(114))!;
    expect(again.items.single.link.ayah, 2);
    await play(again);
    nas = await h.loadMastery(114);
    expect(nas.needsRefresh, isFalse);
    expect(nas.medalAt, earned);
    final states = await h.masteryRepository.verses(114);
    final today = LocalDate.fromDateTime(h.now);
    expect(states[2]!.state.checkOn, today.addDays(30));
    expect(states[1]!.state.checkOn, today.addDays(89));
  });

  test('a repeated text is learned once', () async {
    await learn(109);
    final kafirun = await h.loadMastery(109);
    // 109:5 says 109:3 again.
    expect((kafirun.verseCount, kafirun.total), (6, 5));
    h.nextDay();
    await play(await h.startMastery.confirm(109));
    expect((await h.loadMastery(109)).medalAt, isNotNull);
  });

  test('the surah to go on with, then the one advised', () async {
    var all = await h.loadMastery.all();
    expect((all.started.length, all.current, all.suggested), (0, null, 114));

    await learn(114);
    h.now = h.now.add(const Duration(hours: 1));
    await discover(67);
    all = await h.loadMastery.all();
    expect([for (final s in all.started) s.surah], [67, 114]);
    expect(all.current!.surah, 67);
    // The verses to confirm go first.
    h.nextDay();
    expect((await h.loadMastery.all()).current!.surah, 114);
    await play(await h.startMastery.confirm(114));
    all = await h.loadMastery.all();
    expect((all.current!.surah, all.suggested), (67, 113));
    expect(await h.loadMastery.nextAfter(114), 113);
    expect(LoadMasteryUseCase.suggestedAfter(1, const {114}), 113);
    expect(
      LoadMasteryUseCase.suggestedAfter(5, {
        for (var surah = 1; surah <= 114; surah++) surah,
      }),
      isNull,
    );
  });

  test('a finished game keeps its answers and result, not its texts', () async {
    await learn(114);
    await discover(113);
    await h.startMastery.practice((await h.loadMastery(113)).steps.first.step);
    final rows = await h.database.db.query(
      QuizSchema.sessions,
      where: 'ref = ?',
      whereArgs: ['verset:114:1-6'],
    );
    expect(rows.single['items_json'], '[]');
    expect(rows.single['result_json'], isNotNull);
    expect(await h.database.db.query(QuizSchema.answers), hasLength(12));
  });

  test('the medal shows in the collection, with the days it took', () async {
    await learn(103);
    expect((await h.loadMastery(103)).daysToMedal, isNull);
    h.nextDay(4);
    await play(await h.startMastery.confirm(103));
    expect((await h.loadMastery(103)).daysToMedal, 5);
    final asr = (await h.collection())!.of(103);
    expect(asr.medalAt, h.now.toUtc());
    // The medal asks nothing about the number of the surah.
    expect((asr.completed, asr.stepsDone), (false, 0));
    expect((await h.loadMastery.all()).suggestedName, 'An-Nas');
  });

  test('« Recommencer à zéro » empties the path', () async {
    await learn(114);
    await h.progress.clear();
    expect((await h.loadMastery(114)).started, isFalse);
    expect(await h.masteryRepository.allVerses(), isEmpty);
  });

  test('the days of practice count these answers too', () async {
    await play(await h.startMastery.practice(await discover(108)));
    expect(await h.progress.answersOn(LocalDate.fromDateTime(h.now)), 6);
  });
}
