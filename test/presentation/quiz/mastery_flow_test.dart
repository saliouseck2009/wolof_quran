import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/entities/quiz/mastery.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/mastery_usecases.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/medal_coin.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late QuizGameHarness h;

  Future<void> create(WidgetTester tester) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve'],
        enabledGames: {'collection', 'maitrise'},
      );
      // Cached futures must start outside the fake clock.
      await h.loadMastery(114);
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
    for (var ayah = 1; ayah < 6; ayah++) {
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
    await openSurah(tester, 114);
    expect(find.text("6 versets à confirmer aujourd'hui"), findsOneWidget);
    await tapAndSettle(
      tester,
      find.text('Confirmer mes versets'),
      until: question,
    );
    const confirmation = QuizSessionKind.masteryConfirmation;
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
    expect(find.text('À rafraîchir'), findsOneWidget);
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
}
