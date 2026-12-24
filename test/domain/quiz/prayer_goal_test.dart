// « Comprendre ma prière » on a real database and the real content
// (PROPOSITION-RAMADAN.md, B).
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/usecases/quiz/prayer_goal_usecases.dart';

import '../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness h;

  Future<void> create([
    Set<String> games = const {'maitrise', 'ma_priere'},
  ]) async {
    h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve'],
      enabledGames: games,
    );
    addTearDown(h.dispose);
  }

  Future<PrayerGoal> goal() async => (await h.mastery.prayer())!;

  Future<int?> count() =>
      CountPrayerSurahsUseCase(h.masteryRepository, h.rules)();

  /// Learns a surah today, without a mistake.
  Future<void> learn(int surah) async {
    for (final status in (await h.loadMastery(surah)).steps) {
      await h.masteryRepository.discover([
        for (final ayah in status.step.verses) KnowledgeKey.verse(surah, ayah),
      ]);
      var session = await h.startMastery.practice(status.step);
      while (session?.current != null) {
        session = (await h.answer(
          session!,
          correct: true,
          recorder: h.recordMastery,
        )).session;
      }
    }
  }

  Future<void> confirm(int surah) async {
    var session = await h.startMastery.confirm(surah);
    while (session?.current != null) {
      session = (await h.answer(
        session!,
        correct: true,
        recorder: h.recordMastery,
      )).session;
    }
  }

  test('Al-Fatiha, then from An-Nas up to Al-Fil', () async {
    await create();
    final start = await goal();
    expect(start.paths.map((path) => path.surah), PrayerGoal.surahs);
    expect(PrayerGoal.surahs, [
      1,
      for (var surah = 114; surah > 104; surah--) surah,
    ]);
    expect(start.paths.first.name, 'Al-Fatiha');
    expect((start.earned, start.total), (0, 11));
    // 55 verses, one of Al-Kafirun being repeated.
    expect((start.verses, start.learned, start.confirmed), (54, 0, 0));
    expect((start.started, start.completedAt), (false, null));
    expect(start.next!.surah, 1);
  });

  test('closed with its own switch, and with the path it needs', () async {
    for (final games in [
      <String>{},
      {'maitrise'},
      {'ma_priere'},
    ]) {
      await create(games);
      expect(await h.mastery.prayer(), isNull, reason: '$games');
      expect(await count(), isNull, reason: '$games');
      expect((await h.services.quizHome()).prayer, isNull, reason: '$games');
    }
  });

  test('the pace: enough to end at the Korité, never a race', () async {
    await create();
    final start = await goal();
    // The whole month, the eve, then later and later.
    expect(start.versesPerDay(30), 2);
    expect(start.versesPerDay(31), 2);
    expect(start.versesPerDay(20), 3);
    expect(start.versesPerDay(10), 7);
    expect(start.versesPerDay(9), isNull);
    for (final over in [2, 1, 0]) {
      expect(start.versesPerDay(over), isNull, reason: '$over');
    }
    // What it says is enough: every verse is learned two days before the
    // end, whatever the day it starts.
    for (var days = 10; days <= 31; days++) {
      expect(start.versesPerDay(days)! * (days - 2), greaterThanOrEqualTo(54));
    }
  });

  test('the surah to go on with', () async {
    await create();
    // Chosen freely: the one started goes before Al-Fatiha.
    await h.masteryRepository.discover([KnowledgeKey.verse(112, 1)]);
    expect((await goal()).next!.surah, 112);
    await learn(112);
    // To confirm tomorrow: another one can be started today.
    expect((await goal()).next!.surah, 1);
    h.nextDay();
    expect((await goal()).next!.surah, 112);
    await confirm(112);
    var now = await goal();
    expect((now.earned, await count()), (1, 1));
    expect(now.next!.surah, 1);

    // After a surah: the next one without its medal, then back to the
    // start. A surah out of the goal has none.
    expect(now.nextAfter(1)!.surah, 114);
    expect(now.nextAfter(113)!.surah, 111);
    expect(now.nextAfter(105)!.surah, 1);
    expect(now.nextAfter(67), isNull);
    expect(await h.mastery.following(113), (111, 'Al-Masad'));
    // Without the goal: down from the surah, as before.
    expect((await h.mastery.following(67))!.$1, 66);
    now = await goal();
    expect(now.paths.where((path) => path.medalAt != null).single.surah, 112);
  });

  test('on the quiz home, the path speaks of the other surahs', () async {
    await create();
    await learn(1);
    var home = await h.services.quizHome();
    expect(home.prayer!.learned, 7);
    expect((home.mastery!.current, home.mastery!.suggested), (null, 104));
    await h.masteryRepository.discover([KnowledgeKey.verse(67, 1)]);
    home = await h.services.quizHome();
    expect(home.mastery!.current!.surah, 67);
  });

  test('from nothing to the eleven surahs, two verses a day', () async {
    await create();
    const month = 30;
    int? won;
    for (var day = 1; day <= month && won == null; day++) {
      final perDay = (await goal()).versesPerDay(month - day + 1);
      final before = (await goal()).learned;
      // What waits, then surahs until the pace of the day is reached.
      for (final path in (await goal()).paths) {
        if (path.toConfirm > 0) await confirm(path.surah);
      }
      while (true) {
        final now = await goal();
        final next = now.next;
        if (next?.openStep == null || now.learned - before >= (perDay ?? 0)) {
          break;
        }
        await learn(next!.surah);
      }
      if ((await goal()).isComplete) won = day;
      if (won == null) h.nextDay();
    }
    final end = await goal();
    expect(won, lessThanOrEqualTo(month));
    expect((end.earned, end.confirmed, await count()), (11, 54, 11));
    expect(end.completedAt, isNotNull);
    expect(end.next, isNull);
    expect(end.versesPerDay(10), isNull);
    // The path goes on with the other surahs.
    expect(await h.mastery.following(105), (104, 'Al-Humaza'));

    // A month later verses are asked again: nothing won is lost.
    h.nextDay(31);
    final later = await goal();
    expect(later.isComplete, isTrue);
    expect(later.next!.toCheck, greaterThan(0));
  });
}
