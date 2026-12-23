import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_text_styles.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  late QuizGameHarness h;

  setUpAll(() => initializeDateFormatting('fr'));

  /// Plays [mancheId] on the harness day, missing the questions whose
  /// index is in [missed].
  Future<void> play(
    String mancheId, {
    Set<int> missed = const {},
    QuizGameHarness? harness,
  }) async {
    final game = harness ?? h;
    var session = await game.startManche(mancheId);
    var index = 0;
    while (session.current != null) {
      session = (await game.answer(
        session,
        correct: !missed.contains(index++),
      )).session;
    }
  }

  Future<void> openRevision(
    WidgetTester tester,
    Future<void> Function() before,
  ) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create();
      await before();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = h.services;
    await tester.pumpWidget(
      MaterialApp(
        initialRoute: '/start',
        onGenerateRoute: (settings) => settings.name == '/start'
            ? MaterialPageRoute(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed(RevisionPage.routeName),
                    child: const Text('open'),
                  ),
                ),
              )
            : quizTestRoutes(settings, services),
      ),
    );
    await tester.tap(find.text('open'));
    await pumpUntilFound(tester, find.text('Révision'));
  }

  /// No prophet name, Arabic name or round title of [mancheTitle] on screen.
  void expectNeutral({bool allowAnswerMusa = false}) {
    expect(find.text('موسى'), findsNothing);
    expect(find.textContaining('RÉCIT DE'), findsNothing);
    expect(find.textContaining('Récit de Musa'), findsNothing);
    expect(find.textContaining('L’enfance de Musa'), findsNothing);
    expect(find.textContaining('La sortie d’Égypte'), findsNothing);
    if (!allowAnswerMusa) expect(find.textContaining('Musa'), findsNothing);
  }

  testWidgets('Monday mistake, Tuesday revision: neutral, then FunRevFin', (
    tester,
  ) async {
    await openRevision(tester, () async {
      await play('m-musa-1', missed: {0});
      h.nextDay(); // Tuesday
    });

    // FunRev: one card, missed on Monday, nothing that gives the answer.
    expect(find.text('1 question t’attend'), findsOneWidget);
    expect(find.text('1 à revoir'), findsOneWidget);
    expect(find.text('Manquée lundi'), findsOneWidget);
    expect(find.textContaining('manquée lundi'), findsOneWidget);
    expectNeutral();

    // FunRevQ: the neutral band, the reformulated variant 2.
    await tapAndSettle(
      tester,
      find.text('Commencer la révision'),
      until: find.text('RÉVISION'),
    );
    expect(find.text('مراجعة'), findsOneWidget);
    expect(find.text('FORMULÉE AUTREMENT'), findsOneWidget);
    expect(findStep(1, 1), findsOneWidget);
    // The answer itself may be Musa: only the chrome must stay neutral.
    expectNeutral(allowAnswerMusa: true);

    final session = (await tester.runAsync<QuizSession?>(
      () => h.progress.inProgress(QuizSessionKind.revision, 'revision'),
    ))!;
    expect(session.items.single.questionId, 'musa-MS01-v2');
    await tapAndSettle(
      tester,
      find.text(session.items.single.correctChoice.text),
      until: find.text('Continuer'),
    );
    expect(find.text('Trouvé seul'), findsOneWidget);

    // FunRevFin: everything is shown after the answer.
    await tester.tap(find.text('Continuer'));
    await pumpUntilFound(tester, find.text('Tu as retrouvé la réponse !'));
    await pumpUntilFound(tester, find.text('Prochaine révision dans 3 jours'));
    expect(find.text('موسى'), findsOneWidget);
    expect(
      find.text(frenchSpaces(session.items.single.question)),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('step-0-passed')), findsOneWidget);
    expect(find.byKey(const ValueKey('step-1-current')), findsOneWidget);
  });

  testWidgets('musa-MS13: variant 1 without « Formulée autrement »', (
    tester,
  ) async {
    await openRevision(tester, () async {
      await play('m-musa-1');
      await play('m-musa-2');
      await play('m-musa-3', missed: {3}); // MS13
      h.nextDay();
    });

    await tapAndSettle(
      tester,
      find.text('Commencer la révision'),
      until: find.text('RÉVISION'),
    );

    expect(find.text('FORMULÉE AUTREMENT'), findsNothing);
    final session = (await tester.runAsync<QuizSession?>(
      () => h.progress.inProgress(QuizSessionKind.revision, 'revision'),
    ))!;
    expect(session.items.single.questionId, 'musa-MS13-v1');
    expectNeutral(allowAnswerMusa: true);
  });

  testWidgets('a mistake is asked again later; help brings it back tomorrow', (
    tester,
  ) async {
    await openRevision(tester, () async {
      await play('m-musa-1', missed: {0, 1});
      h.nextDay();
    });
    expect(find.text('2 questions t’attendent'), findsOneWidget);

    await tapAndSettle(
      tester,
      find.text('Commencer la révision'),
      until: findStep(1, 2),
    );
    var session = (await tester.runAsync<QuizSession?>(
      () => h.progress.inProgress(QuizSessionKind.revision, 'revision'),
    ))!;
    final first = session.items[0];
    // Wrong on the first one: it comes back at the end (2 cards only).
    await tapAndSettle(
      tester,
      find.text(first.choices.firstWhere((c) => !c.correct).text),
      until: find.text('Presque !'),
    );
    await tester.tap(find.text('Continuer'));
    await pumpUntilFound(tester, findStep(2, 3));

    // The second one with « Retirer une réponse »: with help.
    session = (await tester.runAsync<QuizSession?>(
      () => h.progress.inProgress(QuizSessionKind.revision, 'revision'),
    ))!;
    await tester.tap(find.text('Retirer une réponse'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tapAndSettle(
      tester,
      find.text(session.items[1].correctChoice.text),
      until: find.text('Trouvé avec un indice'),
    );
    await tester.tap(find.text('Continuer'));
    await pumpUntilFound(tester, findStep(3, 3));

    // The retry of the first one, right this time.
    await tapAndSettle(
      tester,
      find.text(first.correctChoice.text),
      until: find.text('Continuer'),
    );
    await tester.tap(find.text('Continuer'));
    await pumpUntilFound(
      tester,
      find.text('Tu as retrouvé 1 réponse(s) sur 2'),
    );
    await pumpUntilFound(tester, find.text('Prochaine révision demain'));
    // Both are due tomorrow: the missed one (step 1) and the helped one.
    expect(find.text('Prochaine révision demain'), findsNWidgets(2));
  });

  testWidgets('FunRevVide: the next revision and what to do meanwhile', (
    tester,
  ) async {
    await openRevision(tester, () => play('m-musa-1', missed: {0}));

    expect(find.text('Rien à revoir aujourd\'hui'), findsOneWidget);
    expect(find.text('0 à revoir'), findsOneWidget);
    expect(find.text('Prochaine révision mardi'), findsOneWidget);
    expect(find.text('1 question'), findsOneWidget);
    expect(find.text('MAR'), findsOneWidget);
    expect(find.text('En attendant, tu peux…'), findsOneWidget);
    expect(find.text('Continuer Musa'), findsOneWidget);
    expect(find.text('Manche 2 · Musa face à Pharaon'), findsOneWidget);
    expect(find.text('Commencer la révision'), findsNothing);
    // Never the question missed: it would give the answer away.
    expect(find.textContaining('recueille'), findsNothing);

    await tapAndSettle(
      tester,
      find.text('Une manche rapide'),
      until: find.textContaining('· 1/3'),
    );
  });

  testWidgets('the « à revoir » count is the same everywhere', (tester) async {
    await tester.runAsync(() async {
      final local = await QuizGameHarness.create();
      try {
        await play('m-musa-1', missed: {0, 1}, harness: local);
        local.nextDay();
        expect(await local.services.countDueReviews(), 2);
        var revision = (await local.startRevision())!;
        revision = (await local.answer(revision, correct: true)).session;
        expect(await local.services.countDueReviews(), 1);
      } finally {
        await local.dispose();
      }
    });
  });
}
