import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_game_usecases.dart';
import 'package:wolof_quran/presentation/views/quiz/quick_round_page.dart';
import 'package:wolof_quran/presentation/views/quiz/recits_page.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  late QuizGameHarness h;

  Future<void> open(
    WidgetTester tester,
    String route, {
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
                    onPressed: () => Navigator.of(context).pushNamed(route),
                    child: const Text('open'),
                  ),
                ),
              )
            : quizTestRoutes(settings, services),
      ),
    );
    await tester.tap(find.text('open'));
  }

  testWidgets('FunRecits: stars, « En cours », tiles, open a story', (
    tester,
  ) async {
    await open(
      tester,
      RecitsPage.routeName,
      before: () async {
        var s = await h.startManche('m-musa-1');
        while (s.current != null) {
          s = (await h.answer(s, correct: true)).session;
        }
      },
    );
    await pumpUntilFound(tester, find.text('Récits du Coran'));

    expect(find.text('18 récits · 33 manches'), findsOneWidget);
    expect(find.text('3 / 99'), findsOneWidget);
    expect(find.text('EN COURS'), findsOneWidget);
    expect(find.text('Manche 2 · Musa face à Pharaon'), findsOneWidget);
    expect(find.text('Dans l’ordre des prophètes'), findsOneWidget);
    expect(find.text('Adam'), findsOneWidget);
    expect(find.text('1 manche · 6 questions'), findsWidgets);

    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('recits-medals')),
      until: find.text('Mes médailles'),
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapAndSettle(
      tester,
      find.text('Adam'),
      until: find.text('Commencer le récit'),
    );
  });

  testWidgets('a quick round played to its short summary', (tester) async {
    await open(tester, QuickRoundPage.routeName);
    await pumpUntilFound(tester, find.textContaining('· 1/3'));

    for (var q = 1; q <= 3; q++) {
      final session = await tester.runAsync(
        () => h.progress.inProgress(
          QuizSessionKind.quickRound,
          StartQuickRoundUseCase.allStories,
        ),
      );
      final item = session!.items[session.current!.itemIndex];
      await tapAndSettle(
        tester,
        find.text(item.correctChoice.text),
        until: find.text('Continuer'),
      );
      await tester.tap(find.text('Continuer'));
      await pumpUntilFound(
        tester,
        q < 3 ? find.textContaining('· ${q + 1}/3') : find.text('Terminer'),
      );
    }

    expect(find.text('MANCHE RAPIDE'), findsOneWidget);
    expect(find.text('3 sur 3 trouvées'), findsOneWidget);
    expect(find.text('Tout trouvé ! Rien à revoir demain.'), findsOneWidget);
    expect(await tester.runAsync(h.progress.mancheResults), isEmpty);
  });

  testWidgets('FunRecits fits 320 wide with a doubled font', (tester) async {
    await tester.runAsync(() async => h = await QuizGameHarness.create());
    addTearDown(() => tester.runAsync(h.dispose));
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(2),
        ),
        child: MaterialApp(home: RecitsPage(services: h.services)),
      ),
    );
    await pumpUntilFound(tester, find.text('Récits du Coran'));
    await tester.scrollUntilVisible(
      find.text('Youssouf'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });
}
