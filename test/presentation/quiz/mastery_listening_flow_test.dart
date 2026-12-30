// The mastery path by ear on screen (PROPOSITION-MAITRISE-OREILLE.md).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/entities/quiz/mastery.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_sound.dart';
import 'package:wolof_quran/domain/usecases/quiz/mastery_usecases.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_page.dart';
import 'package:wolof_quran/presentation/views/quiz/medal_pages.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_buttons.dart';

import '../../support/quiz/fake_surah_sound.dart';
import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

const _listening = MasteryWay.listening;

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late QuizGameHarness h;

  Future<void> create(
    WidgetTester tester, {
    Set<String> games = const {'collection', 'maitrise', 'oreille'},
  }) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve'],
        enabledGames: games,
      );
      // Cached futures must start outside the fake clock.
      await h.loadMastery(112);
      await h.masteryItems.verse(112, 1, MasteryDirection.forward);
      await h.services.resources();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> open(WidgetTester tester, String route, Object arguments) =>
      tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          onGenerateInitialRoutes: (_) => [
            quizTestRoutes(
              RouteSettings(name: route, arguments: arguments),
              h.services,
            ),
          ],
          onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
        ),
      );

  /// Lets a write started by the page end, however slow the computer is: the
  /// database takes its transactions in order, so ours comes last.
  Future<void> written(WidgetTester tester) async {
    var isDone = false;
    for (var i = 0; i < 20 || (!isDone && i < 1000); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 5));
      if (i == 10) {
        unawaited(
          h.database.db.transaction((_) async {}).then((_) => isDone = true),
        );
      }
    }
    expect(isDone, isTrue);
  }

  Future<void> openSurah(WidgetTester tester, [int surah = 112]) async {
    await written(tester);
    await open(tester, MasteryPage.routeName, SurahCardArguments(surah));
    await pumpUntilFound(tester, find.text('Les étapes'));
  }

  Finder byKey(String key) => find.byKey(ValueKey(key));

  Future<MasteryStep> learn(MasteryWay way) async {
    final step = (await h.loadMastery(112, way)).steps.single.step;
    await h.masteryRepository.discover([
      for (final ayah in step.verses) KnowledgeKey.verse(112, ayah, way),
    ]);
    var session = await h.startMastery.practice(step, way);
    while (session?.current != null) {
      session = (await h.answer(
        session!,
        correct: true,
        recorder: h.recordMastery,
      )).session;
    }
    return step;
  }

  Future<void> confirm(MasteryWay way, {int? answers}) async {
    var session = await h.startMastery.confirm(112, way);
    var left = answers ?? 100;
    while (session?.current != null && left-- > 0) {
      session = (await h.answer(
        session!,
        correct: true,
        recorder: h.recordMastery,
      )).session;
    }
  }

  testWidgets('one path, two ways: the second one starts from the beginning', (
    tester,
  ) async {
    await create(tester);
    await openSurah(tester);
    expect(find.text('En lisant'), findsOneWidget);
    expect(
      find.textContaining('Apprends la traduction de tous ses versets'),
      findsOneWidget,
    );
    await tester.tap(byKey('way-listening'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Écoute la traduction de ses versets en wolof'),
      findsOneWidget,
    );
    expect(find.text('0 verset confirmé sur 4'), findsOneWidget);
    expect(find.text("Découvrir l'étape 1"), findsOneWidget);
  });

  testWidgets('closed remotely: nothing about listening', (tester) async {
    await create(tester, games: {'maitrise'});
    await openSurah(tester);
    expect(byKey('way-listening'), findsNothing);
    expect(find.text('En lisant'), findsNothing);
  });

  testWidgets('without its audio, a surah offers to download it, then opens '
      'by itself', (tester) async {
    await create(tester);
    h.sounds.state = const SurahSoundMissing(outdated: false);
    await openSurah(tester);
    await tester.tap(byKey('way-listening'));
    await tester.pumpAndSettle();
    await tapAndSettle(
      tester,
      byKey('mastery-next'),
      until: find.text("Il te faut l'audio de la sourate"),
    );
    expect(find.textContaining('environ 1,4 Mo'), findsOneWidget);
    expect(h.clips.played, isEmpty);

    await tester.tap(byKey('sound-action'));
    await tester.pump();
    expect(h.sounds.downloads, [112]);
    expect(find.text('Téléchargement en cours : 0 %'), findsOneWidget);
    h.sounds.state = const SurahSoundLoading(0.42);
    await tester.pump();
    await tester.pump();
    expect(find.text('Téléchargement en cours : 42 %'), findsOneWidget);

    h.sounds.state = const SurahSoundFailed();
    await tester.pump();
    await tester.pump();
    expect(find.text("Le téléchargement n'a pas abouti"), findsOneWidget);
    await tester.tap(byKey('sound-action'));
    expect(h.sounds.downloads, [112, 112]);

    h.sounds.state = null;
    await pumpUntilFound(tester, byKey('whole:112:1'));
    await tester.pump(const Duration(seconds: 1));
    expect(h.clips.played, ['/whole/112-1.mp3']);
    await written(tester);
  });

  testWidgets('a new audio, and a phone without room, say what to do', (
    tester,
  ) async {
    await create(tester);
    final step = (await tester.runAsync(
      () async => (await h.loadMastery(112)).steps.single.step,
    ))!;
    h.sounds.state = const SurahSoundMissing(outdated: true);
    await open(
      tester,
      MasteryDiscoverPage.routeName,
      MasteryStepArguments(step, _listening),
    );
    await pumpUntilFound(
      tester,
      find.text("L'audio de cette sourate a changé"),
    );
    h.sounds.state = const SurahSoundUnprepared();
    await tester.pump();
    await tester.pump();
    expect(find.text("L'audio n'a pas pu être préparé"), findsOneWidget);
    // Nothing to download: it only tries again.
    h.sounds.state = null;
    await tester.pump();
    expect(h.sounds.downloads, isEmpty);
    await pumpUntilFound(tester, byKey('whole:112:1'));
    await written(tester);
  });

  testWidgets('a step by ear: each verse is heard as it comes, then asked '
      'both ways', (tester) async {
    await create(tester);
    await openSurah(tester);
    await tester.tap(byKey('way-listening'));
    await tester.pumpAndSettle();
    await tapAndSettle(
      tester,
      byKey('mastery-next'),
      until: byKey('whole:112:1'),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(h.clips.playing.value, 'whole:112:1');
    await tester.tap(byKey('wolof:112:1'));
    await tester.pump();
    expect(h.clips.playing.value, 'wolof:112:1');
    await tester.tap(byKey('wolof:112:1'));
    await tester.pump();
    expect(h.clips.playing.value, isNull);
    for (var ayah = 2; ayah <= 4; ayah++) {
      await tester.tap(byKey('discover-next'));
      await pumpUntilFound(tester, byKey('whole:112:$ayah'));
      await tester.pump(const Duration(seconds: 1));
      expect(h.clips.playing.value, 'whole:112:$ayah');
    }
    expect(h.clips.played, [
      '/whole/112-1.mp3',
      '/wolof/112-1.mp3',
      for (var ayah = 2; ayah <= 4; ayah++) '/whole/112-$ayah.mp3',
    ]);
    await written(tester);
    h.clips.played.clear();
    await tapAndSettle(
      tester,
      byKey('discover-ready'),
      until: find.textContaining('Quel verset est traduit ici'),
    );

    final cue = find.text('Écouter la traduction');
    final choose = byKey('clip-choose');
    final goOn = byKey('mastery-continue');
    var heard = 0, chosen = 0;
    while (find.byType(MasteryEndPage).evaluate().isEmpty) {
      await pumpUntilFound(
        tester,
        find.byWidgetPredicate(
          (widget) =>
              widget.key == const ValueKey('answer-0') ||
              widget.key == const ValueKey('clip-choose'),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      final session = (await tester.runAsync(
        () => h.progress.inProgress(
          QuizSessionKind.masteryPractice,
          'oreille:112:1-4',
        ),
      ))!;
      final item = session.items[session.current!.itemIndex];
      if (item.context['format'] == 'A') {
        heard++;
        // It plays at once, and the verse asked about is nowhere written.
        expect(h.clips.played.last, '/wolof/112-${item.link.ayah}.mp3');
        expect(h.clips.playing.value, startsWith('cue-'));
        expect(cue, findsOneWidget);
        expect(find.textContaining('112:'), findsNothing);
        await tapAndSettle(
          tester,
          byKey('answer-${item.correctIndex}'),
          until: goOn,
        );
      } else {
        chosen++;
        // Nothing plays before a touch, and nothing can be answered.
        expect(h.clips.playing.value, isNull);
        expect(tester.widget<QuizPrimaryButton>(choose).onPressed, isNull);
        final other = (item.correctIndex + 1) % 3;
        await tester.tap(byKey('clip-$other'));
        await tester.pump();
        await tester.tap(byKey('clip-${item.correctIndex}'));
        await tester.pump();
        expect(h.clips.played.last, '/wolof/112-${item.link.ayah}.mp3');
        final letter = 'ABC'[item.correctIndex];
        expect(find.text('Choisir la traduction $letter'), findsOneWidget);
        await tapAndSettle(tester, choose, until: goOn);
      }
      expect(find.text('Bonne réponse !'), findsOneWidget);
      // The voice stopped with the answer; the verse can be heard again.
      expect(h.clips.playing.value, isNull);
      expect(byKey('whole:112:${item.link.ayah}'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(goOn);
      await written(tester);
    }
    expect((heard, chosen), (4, 4));
    await pumpUntilFound(tester, find.text('Étape 1 apprise !'));
    expect(h.clips.playing.value, isNull);
  });

  testWidgets('a wrong choice shows both verses, to hear again', (
    tester,
  ) async {
    await create(tester);
    final step = (await tester.runAsync(
      () async => (await h.loadMastery(112)).steps.single.step,
    ))!;
    await tester.runAsync(() async {
      await h.masteryRepository.discover([
        for (final ayah in step.verses)
          KnowledgeKey.verse(112, ayah, _listening),
      ]);
    });
    await open(
      tester,
      MasteryGamePage.routeName,
      MasteryGameArguments.practice(step, _listening),
    );
    await pumpUntilFound(tester, byKey('answer-0'));
    final session = (await tester.runAsync(
      () => h.progress.inProgress(
        QuizSessionKind.masteryPractice,
        'oreille:112:1-4',
      ),
    ))!;
    final item = session.items[session.current!.itemIndex];
    final wrong = (item.correctIndex + 1) % item.choices.length;
    await tapAndSettle(
      tester,
      byKey('answer-$wrong'),
      until: byKey('mastery-continue'),
    );
    expect(find.text('Pas cette fois'), findsOneWidget);
    final refs = item.context['refs']!.split(',');
    expect(byKey('wolof:${refs[item.correctIndex]}'), findsOneWidget);
    expect(byKey('wolof:${refs[wrong]}'), findsOneWidget);

    // Leaving the page stops what is heard.
    await tester.tap(byKey('wolof:${refs[wrong]}'));
    await tester.pump();
    expect(h.clips.playing.value, isNotNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(h.clips.playing.value, isNull);
  });

  testWidgets('the voice goes on when the phone turns', (tester) async {
    await create(tester);
    final step = (await tester.runAsync(
      () async => (await h.loadMastery(112)).steps.single.step,
    ))!;
    await open(
      tester,
      MasteryDiscoverPage.routeName,
      MasteryStepArguments(step, _listening),
    );
    await pumpUntilFound(tester, byKey('whole:112:1'));
    await tester.pump(const Duration(seconds: 1));
    tester.view.physicalSize = const Size(844, 390);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.getTopLeft(byKey('discover-next')).dx,
      greaterThan(422),
      reason: 'the buttons are beside the verse',
    );
    expect(h.clips.playing.value, 'whole:112:1');
    expect(h.clips.played, ['/whole/112-1.mp3']);
    await written(tester);
  });

  testWidgets('seen again, the last verse has one way out only', (
    tester,
  ) async {
    await create(tester);
    final step = (await tester.runAsync(() async {
      final step = (await h.loadMastery(112)).steps.single.step;
      await h.masteryRepository.discover([
        for (final ayah in step.verses)
          KnowledgeKey.verse(112, ayah, _listening),
      ]);
      return step;
    }))!;
    await open(
      tester,
      MasteryDiscoverPage.routeName,
      MasteryStepArguments(step, _listening),
    );
    await pumpUntilFound(tester, byKey('discover-skip'));
    await tester.pump(const Duration(seconds: 1));
    expect(byKey('discover-skip').hitTestable(), findsOneWidget);
    for (var ayah = step.start; ayah < step.end; ayah++) {
      await tester.tap(byKey('discover-next'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    expect(byKey('discover-ready'), findsOneWidget);
    expect(byKey('discover-skip').hitTestable(), findsNothing);
    expect(find.semantics.byLabel('Je suis prêt'), findsOne);
    await written(tester);
  });

  testWidgets('a file that cannot be read says so', (tester) async {
    await create(tester);
    h.clips.broken = true;
    final step = (await tester.runAsync(
      () async => (await h.loadMastery(112)).steps.single.step,
    ))!;
    await open(
      tester,
      MasteryDiscoverPage.routeName,
      MasteryStepArguments(step, _listening),
    );
    await pumpUntilFound(
      tester,
      find.text("Ce verset ne peut pas être lu pour l'instant."),
    );
    await written(tester);
  });

  testWidgets('the medal won by ear, then the other way', (tester) async {
    await create(tester);
    await tester.runAsync(() => learn(_listening));
    h.nextDay();
    await tester.runAsync(() => confirm(_listening, answers: 3));
    await openSurah(tester);
    // Opens in the way that waits.
    expect(find.text("1 verset à confirmer aujourd'hui"), findsOneWidget);
    await tapAndSettle(tester, byKey('mastery-next'), until: byKey('answer-0'));
    final session = (await tester.runAsync(
      () => h.progress.inProgress(
        QuizSessionKind.masteryConfirmation,
        'oreille:112',
      ),
    ))!;
    final right = session.items[session.current!.itemIndex].correctIndex;
    await tapAndSettle(
      tester,
      byKey('answer-$right'),
      until: byKey('mastery-continue'),
    );
    await tester.tap(byKey('mastery-continue'));
    await pumpUntilFound(
      tester,
      find.textContaining("Tu reconnais tous ses versets à l'oreille"),
    );
    expect(byKey('medal-share'), findsOneWidget);

    await openSurah(tester);
    expect(
      find.text("Tu reconnais tous ses versets à l'oreille, en wolof."),
      findsOneWidget,
    );
    await tester.tap(byKey('way-reading'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tu as déjà sa médaille'), findsOneWidget);
    await open(tester, MedalPage.routeName, MedalArguments.surah(112));
    await pumpUntilFound(tester, find.text("Apprise à l'oreille, en wolof"));

    // Then by reading: no second medal, and both ways are named.
    await tester.runAsync(() => learn(MasteryWay.reading));
    h.nextDay();
    await tester.runAsync(() => confirm(MasteryWay.reading, answers: 3));
    await open(
      tester,
      MasteryGamePage.routeName,
      const MasteryGameArguments.confirmation(112),
    );
    await pumpUntilFound(tester, byKey('answer-0'));
    final last = (await tester.runAsync(
      () => h.progress.inProgress(
        QuizSessionKind.masteryConfirmation,
        StartMasteryUseCase.surahRef(112),
      ),
    ))!;
    await tapAndSettle(
      tester,
      byKey('answer-${last.items[last.current!.itemIndex].correctIndex}'),
      until: byKey('mastery-continue'),
    );
    await tester.tap(byKey('mastery-continue'));
    await pumpUntilFound(
      tester,
      find.text("Tu connais tous ses versets, en les lisant et à l'oreille."),
    );
    expect(byKey('medal-share'), findsNothing);
    await open(tester, MedalPage.routeName, MedalArguments.surah(112));
    await pumpUntilFound(tester, find.text("Apprise en lisant et à l'oreille"));
  });

  test('the fake audio holds every verse', () {
    expect(FakeSurahSounds.ready(2).verses, hasLength(286));
  });
}
