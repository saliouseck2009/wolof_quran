import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_home_usecase.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_text_styles.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  late QuizGameHarness h;

  setUpAll(() => initializeDateFormatting('fr'));

  Future<void> openHome(
    WidgetTester tester, {
    Future<void> Function()? before,
  }) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create();
      await before?.call();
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
                        Navigator.of(context).pushNamed(QuizHomePage.routeName),
                    child: const Text('open'),
                  ),
                ),
              )
            : quizTestRoutes(settings, services),
      ),
    );
    await tester.tap(find.text('open'));
    await pumpUntilFound(tester, find.text('Choisis ton jeu'));
  }

  testWidgets('FunHubNew, then FunHubFait after the question of the day', (
    tester,
  ) async {
    late String dailyText;
    await openHome(
      tester,
      before: () async {
        final pick = await h.pickDaily(h.clock.today());
        dailyText = (await h.recits.catalog())
            .question(pick.questionId)!
            .question;
      },
    );

    expect(
      find.text(frenchSpaces('TA PREMIÈRE QUESTION · 30 S')),
      findsOneWidget,
    );
    expect(find.text('Jour 1'), findsOneWidget);
    expect(
      find.textContaining('Salam ! Une question par jour'),
      findsOneWidget,
    );
    expect(find.text('Commence par Adam'), findsOneWidget);
    expect(find.text('Manche rapide'), findsOneWidget);
    expect(find.text('à revoir'), findsNothing);
    // The question of the day shows in the gold card.
    expect(find.text(frenchSpaces(dailyText)), findsOneWidget);

    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('daily-card')),
      until: find.text('QUESTION DU JOUR'),
    );
    final game = await tester.runAsync(
      () => h.progress.latestSession(
        QuizSessionKind.dailyQuestion,
        h.clock.today().toIso(),
      ),
    );
    await tapAndSettle(
      tester,
      find.text(game!.items.single.correctChoice.text),
      until: find.text('Bravo !'),
    );
    await tapAndSettle(
      tester,
      find.text('Terminer'),
      until: find.text('QUESTION DU JOUR · FAITE'),
    );

    // FunHubFait, without restarting.
    expect(
      find.text(frenchSpaces('Bravo ! La prochaine arrive demain')),
      findsOneWidget,
    );
    expect(find.text('Touche pour revoir ta réponse'), findsOneWidget);
    expect(find.text('1 jour'), findsOneWidget);
    expect(find.text('à revoir'), findsOneWidget);
  });

  testWidgets('FunHub: the story in progress and « 2 à revoir »', (
    tester,
  ) async {
    await openHome(
      tester,
      before: () async {
        var game = await h.startManche('m-musa-1');
        var i = 0;
        while (game.current != null) {
          game = (await h.answer(game, correct: i++ >= 2)).session;
        }
        h.nextDay();
      },
    );

    expect(find.text(frenchSpaces('QUESTION DU JOUR · 30 S')), findsOneWidget);
    expect(find.text('1 jour'), findsOneWidget);
    expect(find.text('Musa · manche 2 sur 3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('à revoir'), findsOneWidget);

    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('home-revision')),
      until: find.text('2 questions t’attendent'),
    );
  });

  testWidgets('a story finished: the tile invites to the next one', (
    tester,
  ) async {
    await openHome(
      tester,
      before: () async {
        var game = await h.startManche('m-adam-1');
        while (game.current != null) {
          game = (await h.answer(game, correct: true)).session;
        }
      },
    );

    expect(find.text('Continue avec Nuh'), findsOneWidget);
    expect(find.text('Commence par Adam'), findsNothing);
  });

  test('at midnight the card is the question of the day again', () async {
    final local = await QuizGameHarness.create();
    try {
      var game = await local.startDaily();
      game = (await local.answer(game, correct: true)).session;
      expect((await local.services.quizHome()).state, QuizHomeState.dailyDone);
      local.now = DateTime(2026, 12, 15, 0, 0, 10);
      final home = await local.services.quizHome();
      expect(home.state, QuizHomeState.dailyToPlay);
      expect(home.dailyQuestionText, isNot(game.items.single.question));
    } finally {
      await local.dispose();
    }
  });
}
