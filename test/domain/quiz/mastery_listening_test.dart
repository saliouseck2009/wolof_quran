// The mastery path by ear, in Wolof (PROPOSITION-MAITRISE-OREILLE.md).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/domain/entities/quiz/mastery.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/mastery_usecases.dart';

import '../../support/quiz/quiz_game_harness.dart';

const _reading = MasteryWay.reading;
const _listening = MasteryWay.listening;

void main() {
  late QuizGameHarness h;

  Future<void> create(Set<String> games) async {
    h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve'],
      enabledGames: games,
    );
    addTearDown(h.dispose);
  }

  setUp(() => create({'maitrise', 'oreille', 'ma_priere'}));

  Future<QuizSession> play(QuizSession? started, {int wrong = 0}) async {
    var session = started!;
    var left = wrong;
    while (session.current != null) {
      session = (await h.answer(
        session,
        correct: left-- <= 0,
        recorder: h.recordMastery,
      )).session;
    }
    return session;
  }

  Future<void> learn(int surah, MasteryWay way) async {
    for (final status in (await h.loadMastery(surah, way)).steps) {
      await h.masteryRepository.discover([
        for (final ayah in status.step.verses)
          KnowledgeKey.verse(surah, ayah, way),
      ]);
      await play(await h.startMastery.practice(status.step, way));
    }
  }

  Future<void> win(int surah, MasteryWay way) async {
    await learn(surah, way);
    h.nextDay();
    for (
      var session = await h.startMastery.confirm(surah, way);
      session != null;
      session = await h.startMastery.confirm(surah, way)
    ) {
      await play(session);
    }
  }

  test('three translations to hear for every verse of the Quran, all from '
      'its surah and with three different meanings', () async {
    final content = await h.masteryContent();
    final random = Random(5);
    var asked = 0;
    for (var surah = 1; surah <= quran.totalSurahCount; surah++) {
      for (final step in content.plan.stepsOf(surah)) {
        for (final ayah in step.verses) {
          final refs = content.generator
              .question(
                step,
                ayah,
                MasteryDirection.backward,
                random,
                heard: true,
              )
              .refs;
          expect(refs.first, '$surah:$ayah');
          expect(refs, hasLength(3), reason: refs.first);
          expect(refs.toSet(), hasLength(3), reason: refs.first);
          expect(
            refs.every((ref) => ref.startsWith('$surah:')),
            isTrue,
            reason: refs.first,
          );
          expect(
            {for (final ref in refs) content.catalog.translation[ref]},
            hasLength(3),
            reason: refs.first,
          );
          asked++;
        }
      }
    }
    expect(asked, greaterThan(6000));
  });

  test('a verse is asked both ways: heard first, then to be heard', () async {
    final heard = await h.masteryItems.verse(
      112,
      2,
      MasteryDirection.forward,
      _listening,
    );
    expect(heard.questionId, 'oreille:112:2:A');
    expect(heard.knowledgeKey, KnowledgeKey.verse(112, 2, _listening));
    expect(heard.question, 'Quel verset est traduit ici ?');
    expect(MasteryItems.choosesVerse(heard), isTrue);
    expect(MasteryItems.choosesSound(heard), isFalse);
    expect(
      heard.choices[heard.correctIndex].text,
      MasteryCatalog.arabicOf('112:2'),
    );

    final toHear = await h.masteryItems.verse(
      112,
      2,
      MasteryDirection.backward,
      _listening,
    );
    expect(toHear.question, 'Quelle est sa traduction en wolof ?');
    expect(MasteryItems.choosesVerse(toHear), isFalse);
    expect(MasteryItems.choosesSound(toHear), isTrue);
    expect(toHear.choices, hasLength(3));

    // The way that is read did not change.
    final read = await h.masteryItems.verse(112, 2, MasteryDirection.forward);
    expect(MasteryItems.choosesVerse(read), isFalse);
    expect(MasteryItems.choosesSound(read), isFalse);
  });

  test('the medal is won by ear alone, on another day', () async {
    await learn(112, _listening);
    var path = await h.loadMastery(112, _listening);
    expect((path.learned, path.confirmed), (4, 0));
    expect(path.next, MasteryNextKind.comeBack);
    expect(await h.startMastery.confirm(112, _listening), isNull);

    h.nextDay();
    final session = await play(await h.startMastery.confirm(112, _listening));
    expect(session.ref, 'oreille:112');
    // Confirmed from what is heard, never from what is read.
    expect(
      session.items.every((item) => item.questionId.endsWith(':A')),
      isTrue,
    );
    path = await h.loadMastery(112, _listening);
    expect(path.isComplete, isTrue);
    expect(path.medalAt, isNotNull);
    expect(path.daysToMedal, 2);
    expect(await h.masteryRepository.verses(112), isEmpty);
  });

  test('the two ways do not mix, and the medal stays the first one', () async {
    await win(112, _reading);
    final first = (await h.loadMastery(112)).medalAt;
    expect(first, isNotNull);

    var byEar = await h.loadMastery(112, _listening);
    expect((byEar.started, byEar.learned), (false, 0));
    expect(byEar.next, MasteryNextKind.discover);
    expect(byEar.medalAt, first);

    h.nextDay(3);
    await win(112, _listening);
    byEar = await h.loadMastery(112, _listening);
    expect((byEar.isComplete, byEar.medalAt), (true, first));
    expect(await h.masteryRepository.medals(), {112: first});
    // Counted from the first verse shown, in either way.
    expect(byEar.daysToMedal, 2);
  });

  test('verses confirmed in one way are not enough for the medal of the '
      'other', () async {
    await learn(112, _reading);
    await learn(112, _listening);
    h.nextDay();
    var session = (await h.startMastery.confirm(112))!;
    // Two of the four by reading, two of the four by ear.
    for (var i = 0; i < 2; i++) {
      session = (await h.answer(
        session,
        correct: true,
        recorder: h.recordMastery,
      )).session;
    }
    session = (await h.startMastery.confirm(112, _listening))!;
    for (var i = 0; i < 2; i++) {
      session = (await h.answer(
        session,
        correct: true,
        recorder: h.recordMastery,
      )).session;
    }
    expect(await h.masteryRepository.medals(), isEmpty);
  });

  test('a surah opens in the way where something waits, else the last one; '
      'a new one as the surah before', () async {
    Future<MasteryWay> wayOf(int surah) async =>
        (await h.loadMastery(surah)).way;
    expect(await wayOf(114), _reading);

    await learn(114, _reading);
    h.now = h.now.add(const Duration(minutes: 5));
    await learn(114, _listening);
    expect(await wayOf(114), _listening);
    expect(await wayOf(113), _listening);

    h.nextDay();
    await play(await h.startMastery.confirm(114, _listening));
    // The verses read wait to be confirmed.
    expect(await wayOf(114), _reading);
    expect((await h.loadMastery.all()).started.single.way, _reading);
  });

  test('two games of the same step, one in each way, both wait', () async {
    final step = (await h.loadMastery(114)).steps.single.step;
    await h.masteryRepository.discover([
      for (final way in MasteryWay.values)
        for (final ayah in step.verses) KnowledgeKey.verse(114, ayah, way),
    ]);
    final read = (await h.startMastery.practice(step))!;
    final heard = (await h.startMastery.practice(step, _listening))!;
    expect((read.ref, heard.ref), ('verset:114:1-6', 'oreille:114:1-6'));
    expect((await h.startMastery.practice(step))!.id, read.id);
    for (final way in MasteryWay.values) {
      expect(
        (await h.loadMastery(114, way)).steps.single.inProgress,
        isTrue,
        reason: way.name,
      );
    }
  });

  test('closed remotely: only the reading is left, a medal won by ear is '
      'kept', () async {
    await create({'maitrise'});
    await win(112, _listening);
    expect((await h.loadMastery.ways(112)).keys, [_reading]);
    final path = await h.loadMastery(112);
    expect((path.way, path.started), (_reading, false));
    expect(path.medalAt, isNotNull);
    // Nothing of the closed way on the home.
    expect((await h.loadMastery.all()).started, isEmpty);
  });

  test('a surah won, then started by ear, still counts whole in « Comprendre '
      'ma prière »', () async {
    await win(112, _reading);
    h.now = h.now.add(const Duration(minutes: 5));
    await h.masteryRepository.discover([
      KnowledgeKey.verse(112, 1, _listening),
    ]);
    final goal = (await h.mastery.prayer())!;
    final path = goal.paths.firstWhere((path) => path.surah == 112);
    expect((path.way, path.learned), (_listening, 0));
    expect((goal.earned, goal.learned, goal.confirmed), (1, 4, 4));
  });

  test('« Recommencer à zéro » empties both ways', () async {
    await learn(114, _listening);
    await h.progress.clear();
    expect(await h.masteryRepository.allVerses(_listening), isEmpty);
    expect(await h.masteryRepository.lastWay(), isNull);
  });
}
