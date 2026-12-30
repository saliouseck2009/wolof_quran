import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/entities/quiz/mastery.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/mastery_usecases.dart';
import 'package:wolof_quran/presentation/views/quiz/collection_page.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_page.dart';
import 'package:wolof_quran/presentation/views/quiz/medal_pages.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_buttons.dart';
import 'package:wolof_quran/presentation/widgets/quiz/medal_coin.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';
import '../../support/quiz/sound_log.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late QuizGameHarness h;

  Future<void> create(
    WidgetTester tester, {
    Set<String> games = const {'collection', 'maitrise'},
  }) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve'],
        enabledGames: games,
      );
      // Cached futures must start outside the fake clock.
      await h.loadMastery(114);
      await h.masteryItems.verse(114, 1, MasteryDirection.forward);
      await h.services.quizHome();
      await h.services.resources();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> open(
    WidgetTester tester,
    String route, [
    Object? arguments,
    double scale = 1,
  ]) => tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      onGenerateInitialRoutes: (_) => [
        quizTestRoutes(
          RouteSettings(name: route, arguments: arguments),
          h.services,
        ),
      ],
      onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
    ),
  );

  /// Lets a write started by the page end: its transaction needs the test
  /// to pump, and holds every other access to the database.
  Future<void> written(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 5));
    }
  }

  Future<void> openSurah(WidgetTester tester, int surah) async {
    await written(tester);
    await open(tester, MasteryPage.routeName, SurahCardArguments(surah));
    await pumpUntilFound(tester, find.text('Les étapes'));
  }

  Finder byKey(String key) => find.byKey(ValueKey(key));

  final question = byKey('answer-0');

  /// Answers the question on screen of the game [kind], then goes on until
  /// [until] shows. Returns the banner's text.
  Future<void> answer(
    WidgetTester tester,
    QuizSessionKind kind,
    String ref, {
    bool right = true,
    String? says,
    Finder? until,
  }) async {
    final session = (await tester.runAsync(
      () => h.progress.inProgress(kind, ref),
    ))!;
    final item = session.items[session.current!.itemIndex];
    final index = right
        ? item.correctIndex
        : item.choices.indexWhere((choice) => !choice.correct);
    final goOn = byKey('mastery-continue');
    await tapAndSettle(tester, byKey('answer-$index'), until: goOn);
    expect(
      find.text(right ? 'Bonne réponse !' : 'Pas cette fois'),
      findsOneWidget,
    );
    if (says != null) expect(find.textContaining(says), findsOneWidget);
    expect(byKey('quiz-report'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tapAndSettle(tester, goOn, until: until ?? question);
  }

  /// Learns a step without the screens.
  Future<void> learn(MasteryStep step) async {
    await h.masteryRepository.discover([
      for (final ayah in step.verses) KnowledgeKey.verse(step.surah, ayah),
    ]);
    var session = await h.startMastery.practice(step);
    while (session?.current != null) {
      session = (await h.answer(
        session!,
        correct: true,
        recorder: h.recordMastery,
      )).session;
    }
  }

  Future<void> learnSurah(int surah) async {
    for (final step in (await h.masteryContent()).plan.stepsOf(surah)) {
      await learn(step);
    }
  }

  Future<void> confirm(int surah) async {
    while (true) {
      var session = await h.startMastery.confirm(surah);
      if (session == null) return;
      while (session?.current != null) {
        session = (await h.answer(
          session!,
          correct: true,
          recorder: h.recordMastery,
        )).session;
      }
    }
  }

  testWidgets('An-Nas: read, learned, then confirmed the next day, up to its '
      'medal and the next surah', (tester) async {
    final sounds = logQuizSounds();
    await create(tester);
    await openSurah(tester, 114);
    expect(find.text('0 verset confirmé sur 6'), findsOneWidget);
    expect(find.textContaining('étape par étape'), findsOneWidget);
    expect(find.text('Versets 1 à 6'), findsOneWidget);
    expect(find.text('À découvrir'), findsOneWidget);
    expect(tester.widget<MedalCoin>(byKey('mastery-medal')).muted, isTrue);

    // The six verses one by one: the questions wait for the last one.
    await tapAndSettle(
      tester,
      find.text("Découvrir l'étape 1"),
      until: find.text('1 sur 6'),
    );
    final button = tester.getRect(byKey('discover-next'));
    QuizIconButton previous() => tester.widget(byKey('discover-previous'));
    expect(previous().onPressed, isNull);
    await tapAndSettle(
      tester,
      byKey('discover-next'),
      until: find.text('2 sur 6'),
    );
    await tapAndSettle(
      tester,
      byKey('discover-previous'),
      until: find.text('1 sur 6'),
    );
    for (var ayah = 1; ayah < 6; ayah++) {
      // « Verset précédent » never pushes it from under the finger.
      expect(tester.getRect(byKey('discover-next')), button);
      expect(byKey('discover-ready'), findsNothing);
      expect(byKey('discover-skip'), findsNothing);
      await tapAndSettle(
        tester,
        byKey('discover-next'),
        until: find.text('${ayah + 1} sur 6'),
      );
    }
    await tapAndSettle(tester, find.text('Je suis prêt'), until: question);

    // Four choices, no help, and the verses learned instead of the turns.
    expect(byKey('answer-3'), findsOneWidget);
    expect(byKey('help-remove'), findsNothing);
    expect(find.text('0 verset su sur 6'), findsOneWidget);
    const practice = QuizSessionKind.masteryPractice;
    const step = 'verset:114:1-6';
    await answer(
      tester,
      practice,
      step,
      right: false,
      says: 'reviendra un peu plus tard',
    );
    await answer(tester, practice, step, says: "dans l'autre sens");
    expect(find.text('0 verset su sur 6'), findsOneWidget);

    // Leaving keeps everything, and says where one is.
    await tapAndSettle(
      tester,
      byKey('quiz-close'),
      until: find.text('Faire une pause ?'),
    );
    await tapAndSettle(
      tester,
      find.text("Arrêter pour l'instant"),
      until: find.text("Reprendre l'étape 1"),
    );
    await tapAndSettle(
      tester,
      find.text("Reprendre l'étape 1"),
      until: question,
    );
    var turns = 0;
    while (question.evaluate().isNotEmpty) {
      await answer(
        tester,
        practice,
        step,
        until: find.byWidgetPredicate(
          (widget) =>
              widget.key == const ValueKey('answer-0') ||
              widget.key == const ValueKey('mastery-back'),
        ),
      );
      expect(++turns, lessThan(20));
    }
    // Twelve right answers in all, one of them given before the pause.
    expect(turns, 11);
    expect(find.text('Étape 1 apprise !'), findsOneWidget);
    expect(find.text('6 versets sus sur 6'), findsOneWidget);
    expect(byKey('mastery-go-on'), findsNothing);

    // The same day, nothing is to confirm.
    await tapAndSettle(
      tester,
      find.text('Revenir à la sourate'),
      until: find.text('Reviens demain'),
    );
    expect(byKey('mastery-next'), findsNothing);
    expect(find.text('Sourate suivante · Al-Falaq'), findsOneWidget);

    // The next day.
    h.nextDay();
    h.settings.value = const QuizSettings(sounds: true);
    await openSurah(tester, 114);
    expect(find.text("6 versets à confirmer aujourd'hui"), findsOneWidget);
    await tapAndSettle(
      tester,
      find.text('Confirmer mes versets'),
      until: question,
    );
    const confirmation = QuizSessionKind.masteryConfirmation;
    expect(sounds, isEmpty, reason: 'off until now');
    for (var i = 0; i < 5; i++) {
      await answer(tester, confirmation, 'verset:114', says: 'est confirmé');
    }
    await answer(
      tester,
      confirmation,
      'verset:114',
      until: find.text('NOUVELLE MÉDAILLE'),
    );
    expect(find.byType(MedalRays), findsOneWidget);
    expect(find.text('Partager ma médaille'), findsOneWidget);
    expect(sounds, [for (var i = 0; i < 6; i++) 'right', 'medal']);

    // On to the next one.
    await tapAndSettle(
      tester,
      find.text('Sourate suivante · Al-Falaq'),
      until: find.text('SOURATE 113 · 5 VERSETS'),
    );
    await openSurah(tester, 114);
    expect(find.text('Médaille obtenue le 15 décembre'), findsOneWidget);
    expect(find.text('Confirmée'), findsOneWidget);
    expect(tester.widget<MedalCoin>(byKey('mastery-medal')).muted, isFalse);
  });

  testWidgets('a verse missed in a confirmation is learned again; the others '
      'stay confirmed', (tester) async {
    await create(tester);
    await tester.runAsync(() => learnSurah(103));
    h.nextDay();
    await open(
      tester,
      MasteryGamePage.routeName,
      const MasteryGameArguments.confirmation(103),
    );
    await pumpUntilFound(tester, question);
    const kind = QuizSessionKind.masteryConfirmation;
    await answer(tester, kind, 'verset:103');
    await answer(
      tester,
      kind,
      'verset:103',
      right: false,
      says: 'à réapprendre',
    );
    await answer(
      tester,
      kind,
      'verset:103',
      until: find.text('2 versets confirmés !'),
    );
    expect(find.byType(MedalRays), findsNothing);
    expect(
      find.text('Encore 1 verset à confirmer pour gagner la médaille.'),
      findsOneWidget,
    );
    expect(find.text('À réapprendre'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.text('Réapprendre ces versets'),
      until: question,
    );
    // Only the one missed is asked.
    expect(find.text('2 versets sus sur 3'), findsOneWidget);
  });

  testWidgets('a check goes on with the verse missed tomorrow, and never '
      'takes the medal back', (tester) async {
    await create(tester);
    await tester.runAsync(() async {
      await learnSurah(103);
      h.nextDay();
      await confirm(103);
    });
    h.nextDay(30);
    await openSurah(tester, 103);
    expect(find.text('3 versets à vérifier'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.text('Vérifier mes versets'),
      until: question,
    );
    const kind = QuizSessionKind.masteryUpkeep;
    await answer(tester, kind, 'verset:103', right: false, says: 'demain');
    await answer(tester, kind, 'verset:103', says: "Tu t'en souviens.");
    await answer(tester, kind, 'verset:103', until: find.text('À rafraîchir'));
    expect(find.text('2 bonnes réponses sur 3.'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.text('Revenir à la sourate'),
      until: find.text('Les étapes'),
    );
    // The path loads again under the page that leaves.
    await pumpUntilFound(tester, find.text('À rafraîchir'));
    expect(find.text('3 versets confirmés sur 3'), findsOneWidget);
    expect(tester.widget<MedalCoin>(byKey('mastery-medal')).muted, isFalse);
  });

  testWidgets('a long surah: a step left half read opens where it was left, '
      'and a step known is read again without questions', (tester) async {
    await create(tester);
    late final List<MasteryStep> steps;
    await tester.runAsync(() async {
      steps = (await h.masteryContent()).plan.stepsOf(36);
      await learn(steps.first);
      await h.masteryRepository.discover([
        for (final ayah in steps[1].verses.take(3))
          KnowledgeKey.verse(36, ayah),
      ]);
    });
    await openSurah(tester, 36);
    expect(find.text('SOURATE 36 · 83 VERSETS'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.text("Découvrir l'étape 2"),
      until: find.text('4 sur ${steps[1].end - steps[1].start + 1}'),
    );
    await written(tester);

    // The first verse is made of letters: shown, never asked.
    await openSurah(tester, 36);
    await tapAndSettle(
      tester,
      byKey('step-1'),
      until: find.text('1 sur ${steps[0].end}'),
    );
    expect(find.textContaining('Des lettres isolées'), findsOneWidget);
    await tapAndSettle(
      tester,
      byKey('discover-skip'),
      until: find.text('Les étapes'),
    );
    expect(question, findsNothing);
  });

  testWidgets('a game with nothing left to ask goes back', (tester) async {
    await create(tester);
    await openSurah(tester, 114);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed(
      MasteryGamePage.routeName,
      arguments: const MasteryGameArguments.confirmation(114),
    );
    await pumpUntilFound(tester, find.byType(MasteryGamePage));
    for (
      var i = 0;
      i < 200 && find.byType(MasteryGamePage).evaluate().isNotEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(MasteryGamePage), findsNothing);
    expect(find.text('Les étapes'), findsOneWidget);
    expect(
      (await tester.runAsync(() => h.loadMastery(114)))!.next,
      MasteryNextKind.discover,
    );
  });

  testWidgets('from the quiz home to the path, then the medal in the '
      'collection and among the others', (tester) async {
    await create(tester);
    await open(tester, QuizHomePage.routeName);
    await pumpUntilFound(tester, byKey('home-maitrise'));
    expect(
      find.text('Verset par verset, en commençant par An-Nas'),
      findsOneWidget,
    );
    await tapAndSettle(
      tester,
      byKey('home-maitrise'),
      until: find.text('SOURATE 114 · 6 VERSETS'),
    );

    // A surah whose facts are still to find can be learned.
    await open(tester, SurahCardPage.routeName, const SurahCardArguments(103));
    await pumpUntilFound(tester, byKey('surah-medal'));
    expect(
      find.text('Apprends la traduction de ses 3 versets'),
      findsOneWidget,
    );
    expect(byKey('surah-find'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.text('Apprendre ses versets'),
      until: find.text('SOURATE 103 · 3 VERSETS'),
    );

    await tester.runAsync(() => learnSurah(103));
    await open(tester, QuizHomePage.routeName);
    await pumpUntilFound(tester, find.text("Al-'Asr · à confirmer demain"));
    h.nextDay();
    await tester.runAsync(() => confirm(103));

    await open(tester, CollectionPage.routeName);
    await pumpUntilFound(tester, byKey('collection-medals'));
    await tapAndSettle(
      tester,
      byKey('collection-medals'),
      until: find.text('Sourates du Coran'),
    );
    expect(find.text('une médaille par sourate apprise'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Sourates du Coran')).dy,
      lessThan(tester.getTopLeft(find.text('Récits du Coran')).dy),
    );
    await tapAndSettle(
      tester,
      find.text("Al-'Asr"),
      until: find.text('Voir la sourate'),
    );
    for (final (value, label) in [
      ('3', 'versets'),
      ('1', 'étape'),
      ('2', 'jours'),
    ]) {
      expect(find.text(value), findsOneWidget);
      expect(find.text(label), findsOneWidget);
    }
    await tapAndSettle(
      tester,
      find.text('Voir la sourate'),
      until: find.text('Médaille obtenue le 15 décembre'),
    );
  });

  testWidgets('with the path closed, neither its card nor a medal to win', (
    tester,
  ) async {
    await create(tester, games: const {'collection'});
    await open(tester, QuizHomePage.routeName);
    await pumpUntilFound(tester, byKey('home-collection'));
    expect(byKey('home-maitrise'), findsNothing);
    await open(tester, SurahCardPage.routeName, const SurahCardArguments(112));
    await pumpUntilFound(tester, find.text('SOURATE 112'));
    expect(byKey('surah-medal'), findsNothing);
    expect(byKey('surah-learn'), findsNothing);
  });

  group('320 wide, text ×2:', () {
    void small(WidgetTester tester) =>
        tester.view.physicalSize = const Size(320, 640);

    Future<void> shows(
      WidgetTester tester,
      String route,
      Object? arguments,
      Finder ready,
    ) async {
      await written(tester);
      await open(tester, route, arguments, 2);
      await pumpUntilFound(tester, ready);
      expect(tester.takeException(), isNull, reason: route);
    }

    testWidgets('long verses asked both ways, and their answers', (
      tester,
    ) async {
      await create(tester);
      small(tester);
      // 8:60 among the long verses of its step, then in the other way.
      final step = (await tester.runAsync(() async {
        final found = (await h.masteryContent()).stepOf(8, 60);
        await h.masteryRepository.discover([
          for (final ayah in found.verses) KnowledgeKey.verse(8, ayah),
        ]);
        return found;
      }))!;
      final ref = StartMasteryUseCase.stepRef(step);
      for (final arabicChoices in [false, true]) {
        await shows(
          tester,
          MasteryGamePage.routeName,
          MasteryGameArguments.practice(step),
          question,
        );
        final session = (await tester.runAsync(
          () => h.progress.inProgress(QuizSessionKind.masteryPractice, ref),
        ))!;
        final item = session.items[session.current!.itemIndex];
        expect(item.context['format'], arabicChoices ? 'B' : 'A');
        final button = byKey('answer-${item.correctIndex}');
        await tester.ensureVisible(button);
        await tester.pump();
        await tester.tapAt(
          tester.getRect(button).topCenter + const Offset(0, 30),
        );
        await pumpUntilFound(tester, byKey('mastery-continue'));
        expect(find.text('Bonne réponse !'), findsOneWidget);
        expect(tester.takeException(), isNull);
        // The other verses of the step, up to the second way.
        await written(tester);
        await tester.runAsync(() async {
          var left = await h.startMastery.practice(step);
          while (left?.current != null &&
              left!.items[left.current!.itemIndex].context['format'] == 'A') {
            left = (await h.answer(
              left,
              correct: true,
              recorder: h.recordMastery,
            )).session;
          }
        });
      }
    });

    testWidgets('the ends, the medal, its image and the medals', (
      tester,
    ) async {
      await create(tester);
      small(tester);
      Future<QuizSession> play(
        Future<QuizSession?> start, {
        required bool right,
      }) async {
        var session = (await start)!;
        while (session.current != null) {
          session = (await h.answer(
            session,
            correct: right,
            recorder: h.recordMastery,
          )).session;
        }
        return session;
      }

      final step = (await tester.runAsync(
        h.masteryContent.call,
      ))!.plan.stepsOf(103).single;
      for (final (game, title) in [
        (
          () async {
            await h.masteryRepository.discover([
              for (final ayah in step.verses) KnowledgeKey.verse(103, ayah),
            ]);
            return play(h.startMastery.practice(step), right: true);
          },
          'Étape 1 apprise !',
        ),
        (
          () {
            h.nextDay();
            return play(h.startMastery.confirm(103), right: false);
          },
          "Rien n'est perdu",
        ),
        (
          () async {
            await play(h.startMastery.practice(step), right: true);
            h.nextDay();
            return play(h.startMastery.confirm(103), right: true);
          },
          'NOUVELLE MÉDAILLE',
        ),
        (
          () {
            h.nextDay(31);
            return play(h.startMastery.check(103), right: false);
          },
          'À rafraîchir',
        ),
      ]) {
        await written(tester);
        final session = (await tester.runAsync(game))!;
        await shows(
          tester,
          MasteryEndPage.routeName,
          MasteryEndArguments(session),
          find.text(title),
        );
      }
      await shows(
        tester,
        MedalPage.routeName,
        MedalArguments.surah(103),
        find.text("Al-'Asr"),
      );
      await shows(
        tester,
        MedalSharePage.routeName,
        MedalArguments.surah(103),
        find.text('Versets appris · 1 médaille de sourate'),
      );
      await shows(
        tester,
        MedalsPage.routeName,
        null,
        find.text('Mes médailles'),
      );
      await tester.scrollUntilVisible(find.text('Sourates du Coran'), 300);
      expect(tester.takeException(), isNull);
    });
  });
}
