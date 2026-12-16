import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/presentation/views/quiz/daily_question_page.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  late QuizGameHarness h;

  setUpAll(() => initializeDateFormatting('fr'));

  Future<void> open(WidgetTester tester, {bool create = true}) async {
    if (create) {
      await tester.runAsync(() async => h = await QuizGameHarness.create());
      addTearDown(() => tester.runAsync(h.dispose));
    }
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = h.services;
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        initialRoute: '/start',
        onGenerateRoute: (settings) => settings.name == '/start'
            ? MaterialPageRoute(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).pushNamed(DailyQuestionPage.routeName),
                    child: const Text('open'),
                  ),
                ),
              )
            : quizTestRoutes(settings, services),
      ),
    );
    await tester.tap(find.text('open'));
    await pumpUntilFound(tester, find.text('QUESTION DU JOUR'));
  }

  Future<QuizSession> todaysGame(WidgetTester tester) async =>
      (await tester.runAsync(
        () => h.progress.latestSession(
          QuizSessionKind.dailyQuestion,
          h.clock.today().toIso(),
        ),
      ))!;

  testWidgets('FunQdj, a right answer: FunQdjFin, day validated', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('Lundi 14 décembre'), findsOneWidget);
    expect(find.text('RÉCIT D’ADAM'), findsOneWidget);
    expect(find.text('Un coup de pouce ?'), findsOneWidget);

    final item = (await todaysGame(tester)).items.single;
    await tapAndSettle(
      tester,
      find.text(item.correctChoice.text),
      until: find.text('Bravo !'),
    );

    expect(find.text('Jour validé · 1 jour'), findsOneWidget);
    expect(find.text('1 jour'), findsOneWidget);
    expect(find.text('Encore 3 questions sur Adam'), findsOneWidget);
    expect(find.text('Terminer'), findsOneWidget);
    expect(
      await tester.runAsync(() => h.progress.answersOn(h.clock.today())),
      1,
    );

    // « Encore 3 questions »: a quick round of the same story.
    await tapAndSettle(
      tester,
      find.text('Encore 3 questions sur Adam'),
      until: find.textContaining('· 1/3'),
    );
    final round = await tester.runAsync(
      () => h.progress.inProgress(QuizSessionKind.quickRound, 'adam'),
    );
    expect(
      round!.items.map((i) => i.questionId),
      isNot(contains(item.questionId)),
    );
  });

  testWidgets('a mistake: FunQdjOups, validated anyway, then read-only', (
    tester,
  ) async {
    await open(tester);
    final item = (await todaysGame(tester)).items.single;
    final wrong = item.choices.firstWhere((choice) => !choice.correct);

    await tapAndSettle(
      tester,
      find.text(wrong.text),
      until: find.text('Pas cette fois !'),
    );
    expect(
      find.textContaining('Jour validé quand même · 1 jour.'),
      findsOneWidget,
    );
    expect(find.text('Rattrape-toi : 3 questions'), findsOneWidget);
    await tester.tap(find.text('Terminer'));
    await tester.pumpAndSettle();

    // Opened again the same day: the answer, read-only.
    await open(tester, create: false);
    expect(find.text('Pas cette fois !'), findsOneWidget);
    expect(find.text('Rattrape-toi : 3 questions'), findsNothing);
    expect(find.text('Terminer'), findsOneWidget);
    expect(
      await tester.runAsync(() => h.progress.answersOn(h.clock.today())),
      1,
    );
  });

  testWidgets('leaving before answering records nothing', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('quiz-close')));
    await tester.pumpAndSettle();

    expect(find.text('open'), findsOneWidget);
    expect(
      await tester.runAsync(() => h.progress.answersOn(h.clock.today())),
      0,
    );
  });
}
