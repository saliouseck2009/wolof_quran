import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/presentation/views/quiz/daily_question_page.dart';
import 'package:wolof_quran/presentation/views/quiz/medal_pages.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_settings_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quick_round_page.dart';
import 'package:wolof_quran/presentation/views/quiz/recit_page.dart';
import 'package:wolof_quran/presentation/views/quiz/recits_page.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_page.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

/// Recette (V16), display: no text cut on a 320 wide screen with the
/// system font doubled, on the screens of the 1.5.0.
void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  final screens = <String, (String, Object?, String)>{
    'revision with cards due': (
      RevisionPage.routeName,
      'missed',
      'Commencer la révision',
    ),
    'revision question': (RevisionGamePage.routeName, 'missed', 'RÉVISION'),
    'story': (RecitPage.routeName, const RecitArguments('musa'), 'Musa'),
    'story list': (RecitsPage.routeName, null, 'Récits du Coran'),
    'quick round': (QuickRoundPage.routeName, null, '1/3'),
    'quiz home': (QuizHomePage.routeName, null, 'Choisis ton jeu'),
    'question of the day': (
      DailyQuestionPage.routeName,
      null,
      'QUESTION DU JOUR',
    ),
    'settings': (QuizSettingsPage.routeName, null, 'RAPPEL'),
    'empty revision': (
      RevisionPage.routeName,
      null,
      "Rien à revoir aujourd'hui",
    ),
    'medals': (MedalsPage.routeName, null, 'Mes médailles'),
    'medal': (MedalPage.routeName, const MedalArguments('adam'), 'Adam'),
    'new medal': (
      MedalUnlockPage.routeName,
      const MedalArguments('adam'),
      'NOUVELLE MÉDAILLE',
    ),
    'share': (
      MedalSharePage.routeName,
      const MedalArguments('adam'),
      'Partager ta médaille',
    ),
  };

  for (final MapEntry(key: name, value: (route, arguments, marker))
      in screens.entries) {
    testWidgets('$name fits 320 wide with a doubled font', (tester) async {
      late QuizGameHarness h;
      await tester.runAsync(() async {
        h = await QuizGameHarness.create();
        final missed = arguments == 'missed';
        var game = await h.startManche('m-adam-1');
        while (game.current != null) {
          game = (await h.answer(game, correct: !missed)).session;
        }
        if (missed) h.nextDay();
      });
      addTearDown(() => tester.runAsync(h.dispose));
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final services = h.services;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2),
          ),
          child: MaterialApp(
            initialRoute: '/start',
            onGenerateRoute: (settings) => settings.name == '/start'
                ? MaterialPageRoute(
                    builder: (context) => Scaffold(
                      body: TextButton(
                        onPressed: () => Navigator.of(context).pushNamed(
                          route,
                          arguments: arguments == 'missed' ? null : arguments,
                        ),
                        child: const Text('open'),
                      ),
                    ),
                  )
                : quizTestRoutes(settings, services),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await pumpUntilFound(
        tester,
        find.textContaining(marker, skipOffstage: false),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Overflows are reported by the framework and fail the test.
    });
  }

  testWidgets('medals: two per row when the names no longer hold in three', (
    tester,
  ) async {
    late QuizGameHarness h;
    await tester.runAsync(() async => h = await QuizGameHarness.create());
    addTearDown(() => tester.runAsync(h.dispose));
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<double> tileWidth(double scale) async {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(scale),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          initialRoute: MedalsPage.routeName,
          onGenerateInitialRoutes: (name) => [
            quizTestRoutes(RouteSettings(name: name), h.services),
          ],
          onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
        ),
      );
      await pumpUntilFound(tester, find.text('Nuh'));
      final adam = tester.getCenter(find.text('Adam'));
      final nuh = tester.getCenter(find.text('Nuh'));
      return nuh.dx - adam.dx;
    }

    expect(await tileWidth(1), lessThan(130));
    expect(await tileWidth(1.3), greaterThan(150));
  });
}
