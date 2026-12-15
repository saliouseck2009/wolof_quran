import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/usecases/quiz/recit_overview_usecase.dart';

import '../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness h;
  late LoadRecitOverviewUseCase overview;

  setUp(() async {
    h = await QuizGameHarness.create();
    overview = LoadRecitOverviewUseCase(h.recits, h.progress);
  });
  tearDown(() => h.dispose());

  Future<void> finish(String mancheId, {bool allRight = true}) async {
    var session = await h.startManche(mancheId);
    var first = true;
    while (session.current != null) {
      session = (await h.answer(session, correct: allRight || !first)).session;
      first = false;
    }
  }

  test('a new story: round 1 open, the others locked', () async {
    final musa = await overview('musa');

    expect(musa.notStarted, isTrue);
    expect(musa.manches.map((m) => m.unlocked), [true, false, false]);
    expect(musa.next.manche.id, 'm-musa-1');
    expect(musa.stars, 0);
    expect(musa.recit.maxStars, 9);
  });

  test('quitting at question 2 resumes at question 2', () async {
    final session = await h.startManche('m-musa-1');
    await h.answer(session, correct: true);

    final musa = await overview('musa');

    expect(musa.notStarted, isFalse);
    expect(musa.manches.first.resumeAt, 2);
    expect(musa.next.manche.id, 'm-musa-1');
    expect((await h.startManche('m-musa-1')).current!.itemIndex, 1);
  });

  test('round 3 stays locked until round 2 is finished', () async {
    await finish('m-musa-1');
    var musa = await overview('musa');
    expect(musa.manches.map((m) => m.unlocked), [true, true, false]);
    expect(musa.next.manche.id, 'm-musa-2');

    // Round 2 started but not finished: round 3 still locked.
    final session = await h.startManche('m-musa-2');
    await h.answer(session, correct: true);
    musa = await overview('musa');
    expect(musa.manches[2].unlocked, isFalse);

    await finish('m-musa-2', allRight: false);
    musa = await overview('musa');
    expect(musa.manches.map((m) => m.unlocked), [true, true, true]);
    expect(musa.manches.map((m) => m.bestStars), [3, 1, null]);
    expect(musa.finishedCount, 2);
    expect(musa.stars, 4);
  });

  test('replaying keeps the best stars on the story', () async {
    await finish('m-musa-1');
    await finish('m-musa-1', allRight: false);

    final musa = await overview('musa');

    expect(musa.manches.first.bestStars, 3);
  });

  test('stars are saved with the last answer, before any summary', () async {
    var session = await h.startManche('m-musa-1');
    while (session.current != null) {
      session = (await h.answer(session, correct: true)).session;
    }
    // The app is killed here, on the summary: the stars are already there.
    final musa = await overview('musa');
    expect(musa.manches.first.bestStars, 3);
  });
}
