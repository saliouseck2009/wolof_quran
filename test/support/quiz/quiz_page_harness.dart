import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/presentation/views/quiz/manche_bilan_page.dart';
import 'package:wolof_quran/presentation/views/quiz/manche_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_services.dart';
import 'package:wolof_quran/presentation/views/quiz/recit_page.dart';

/// Routes of the quiz pages with injected [services].
Route<dynamic> quizTestRoutes(RouteSettings settings, QuizServices services) {
  final args = settings.arguments;
  final Widget page = switch (settings.name) {
    RecitPage.routeName => RecitPage(
      recitId: (args! as RecitArguments).recitId,
      services: services,
    ),
    MancheGamePage.routeName => MancheGamePage(
      mancheId: (args! as MancheArguments).mancheId,
      services: services,
    ),
    MancheBilanPage.routeName => MancheBilanPage(
      session: (args! as MancheBilanArguments).session,
      services: services,
    ),
    _ => Scaffold(body: Text('route ${settings.name}')),
  };
  return MaterialPageRoute(settings: settings, builder: (_) => page);
}

/// Lets real IO (sqlite, files) run, then pumps, until [finder] shows.
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxRounds = 100,
}) async {
  for (var i = 0; i < maxRounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Not found after waiting: $finder');
}

/// Taps [finder], then lets the IO it starts run.
Future<void> tapAndSettle(
  WidgetTester tester,
  Finder finder, {
  required Finder until,
}) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await pumpUntilFound(tester, until);
  await tester.pump(const Duration(milliseconds: 400));
}
