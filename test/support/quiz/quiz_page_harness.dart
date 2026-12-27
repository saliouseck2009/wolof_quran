import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/navigation/app_routes.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/presentation/views/quiz/collection_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/challenge_end_page.dart';
import 'package:wolof_quran/presentation/views/quiz/challenge_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/challenge_page.dart';
import 'package:wolof_quran/presentation/views/quiz/collection_page.dart';
import 'package:wolof_quran/presentation/views/quiz/duel_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/duel_page.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_page.dart';
import 'package:wolof_quran/presentation/views/quiz/numbers_discover_page.dart';
import 'package:wolof_quran/presentation/views/quiz/numbers_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/manche_bilan_page.dart';
import 'package:wolof_quran/presentation/views/quiz/medal_pages.dart';
import 'package:wolof_quran/presentation/views/quiz/memorisation_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/memorisation_page.dart';
import 'package:wolof_quran/presentation/views/quiz/manche_page.dart';
import 'package:wolof_quran/presentation/views/quiz/daily_question_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quick_round_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_settings_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_calendar_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_achievements_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_figures_page.dart';
import 'package:wolof_quran/presentation/views/quiz/prayer_goal_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_services.dart';
import 'package:wolof_quran/presentation/views/quiz/recits_page.dart';
import 'package:wolof_quran/presentation/views/quiz/recit_page.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_end_page.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_stepper.dart';

/// The progress dots at question [current] of [total].
Finder findStep(int current, int total) => find.byWidgetPredicate(
  (widget) =>
      widget is QuizStepper &&
      widget.current == current &&
      widget.total == total,
);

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
    RevisionPage.routeName => RevisionPage(services: services),
    RevisionGamePage.routeName => RevisionGamePage(services: services),
    RevisionEndPage.routeName => RevisionEndPage(
      session: (args! as RevisionEndArguments).session,
      services: services,
    ),
    RecitsPage.routeName => RecitsPage(services: services),
    QuizHomePage.routeName => QuizHomePage(services: services),
    QuizSettingsPage.routeName => QuizSettingsPage(services: services),
    MedalsPage.routeName => MedalsPage(
      surahsFirst: args is MedalsArguments && args.surahsFirst,
      services: services,
    ),
    MedalUnlockPage.routeName => MedalUnlockPage(
      recitId: (args! as MedalArguments).recitId,
      services: services,
    ),
    MedalPage.routeName => MedalPage(
      recitId: (args! as MedalArguments).recitId,
      services: services,
    ),
    MedalSharePage.routeName => MedalSharePage(
      recitId: (args! as MedalArguments).recitId,
      services: services,
    ),
    MasteryPage.routeName => MasteryPage(
      surah: (args! as SurahCardArguments).surah,
      services: services,
    ),
    PrayerGoalPage.routeName => PrayerGoalPage(services: services),
    MasteryDiscoverPage.routeName => MasteryDiscoverPage(
      step: (args! as MasteryStepArguments).step,
      way: (args as MasteryStepArguments).way,
      services: services,
    ),
    MasteryGamePage.routeName => MasteryGamePage(
      arguments: args! as MasteryGameArguments,
      services: services,
    ),
    MasteryEndPage.routeName => MasteryEndPage(
      session: (args! as MasteryEndArguments).session,
      services: services,
    ),
    NumbersDiscoverPage.routeName => NumbersDiscoverPage(
      group: (args! as NumberGroupArguments).group,
      services: services,
    ),
    NumbersGamePage.routeName => NumbersGamePage(
      arguments: args! as NumbersGameArguments,
      services: services,
    ),
    NumbersEndPage.routeName => NumbersEndPage(
      session: (args! as NumbersEndArguments).session,
      services: services,
    ),
    MemorisationPage.routeName => MemorisationPage(services: services),
    MemorisationGamePage.routeName => MemorisationGamePage(
      arguments: args! as MemorisationGameArguments,
      services: services,
    ),
    MemorisationEndPage.routeName => MemorisationEndPage(
      session: (args! as MemorisationEndArguments).session,
      services: services,
    ),
    ChallengePage.routeName => ChallengePage(services: services),
    ChallengeGamePage.routeName => ChallengeGamePage(
      arguments: args! as ChallengeGameArguments,
      services: services,
    ),
    ChallengeEndPage.routeName => ChallengeEndPage(
      session: (args! as ChallengeEndArguments).session,
      services: services,
    ),
    DuelPage.routeName => DuelPage(services: services),
    DuelGamePage.routeName => DuelGamePage(
      arguments: args! as DuelGameArguments,
      services: services,
    ),
    PerformancePage.routeName => PerformancePage(services: services),
    PerformanceCalendarPage.routeName => PerformanceCalendarPage(
      services: services,
    ),
    PerformanceAchievementsPage.routeName => PerformanceAchievementsPage(
      services: services,
    ),
    PerformanceFiguresPage.routeName => PerformanceFiguresPage(
      services: services,
    ),
    CollectionPage.routeName => CollectionPage(services: services),
    SurahCardPage.routeName => SurahCardPage(
      surah: (args! as SurahCardArguments).surah,
      services: services,
    ),
    CollectionGamePage.routeName => CollectionGamePage(
      surah: (args! as CollectionGameArguments).surah,
      services: services,
    ),
    DailyQuestionPage.routeName => DailyQuestionPage(services: services),
    QuickRoundPage.routeName => QuickRoundPage(
      arguments: args is QuickRoundArguments
          ? args
          : const QuickRoundArguments(),
      services: services,
    ),
    QuickRoundEndPage.routeName => QuickRoundEndPage(
      session: (args! as QuickRoundEndArguments).session,
      services: services,
    ),
    _ => Scaffold(body: Text('route ${settings.name}')),
  };
  return AppRoutes.quizRoute(settings: settings, view: page);
}

/// Lets real IO (sqlite, files) run, then pumps, until [finder] shows.
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxRounds = 1000,
}) async {
  for (var i = 0; i < maxRounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Not found after waiting: $finder');
}

/// Taps [finder], once it is under the finger (a result comes up from the
/// bottom), then lets the IO it starts run.
Future<void> tapAndSettle(
  WidgetTester tester,
  Finder finder, {
  required Finder until,
}) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  for (var i = 0; i < 20 && finder.hitTestable().evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.ensureVisible(finder);
  }
  await tester.tap(finder);
  await pumpUntilFound(tester, until);
  await tester.pump(const Duration(milliseconds: 400));
}
