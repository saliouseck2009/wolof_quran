// « Comprendre ma prière »: its page, its tile on the quiz home, and the
// medals that lead from one surah to the next.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/config/seasonal_theme_config.dart';
import 'package:wolof_quran/core/config/theme/seasonal_theme.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/domain/usecases/quiz/prayer_goal_usecases.dart';
import 'package:wolof_quran/presentation/cubits/seasonal_theme_cubit.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_page.dart';
import 'package:wolof_quran/presentation/views/quiz/medal_pages.dart';
import 'package:wolof_quran/presentation/views/quiz/prayer_goal_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/medal_coin.dart';

import '../../support/fake_seasonal_theme_repository.dart';
import '../../support/quiz/fit_phones.dart';
import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await loadAppFonts();
  });

  late QuizGameHarness h;

  Future<void> learn(int surah) async {
    for (final status in (await h.loadMastery(surah)).steps) {
      await h.masteryRepository.discover([
        for (final ayah in status.step.verses) KnowledgeKey.verse(surah, ayah),
      ]);
      var session = await h.startMastery.practice(status.step);
      while (session?.current != null) {
        session = (await h.answer(
          session!,
          correct: true,
          recorder: h.recordMastery,
        )).session;
      }
    }
  }

  /// Confirms the verses of [surah], but the last [left] ones.
  Future<void> confirm(int surah, {int left = 0}) async {
    var session = await h.startMastery.confirm(surah);
    while (session?.current != null &&
        session!.items.length - session.answers.length > left) {
      session = (await h.answer(
        session,
        correct: true,
        recorder: h.recordMastery,
      )).session;
    }
  }

  /// [seed] plays before the first page.
  Future<void> create(
    WidgetTester tester, {
    Future<void> Function()? seed,
  }) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve'],
        enabledGames: {'maitrise', 'ma_priere'},
      );
      h.settings.value = const QuizSettings(reminderOffered: true);
      await seed?.call();
      // Cached futures must start outside the fake clock.
      await h.services.quizHome();
      await h.services.resources();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    tester.view.physicalSize = const Size(390, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Opens [route]; [ramadanDay] is today's day of the month, none out of
  /// the season.
  Future<void> open(
    WidgetTester tester,
    String route, {
    Object? arguments,
    int? ramadanDay,
  }) async {
    final today = DateTime(h.now.year, h.now.month, h.now.day);
    final app = MaterialApp(
      key: UniqueKey(),
      onGenerateInitialRoutes: (_) => [
        quizTestRoutes(
          RouteSettings(name: route, arguments: arguments),
          h.services,
        ),
      ],
      onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
    );
    await tester.pumpWidget(
      ramadanDay == null
          ? app
          : BlocProvider(
              key: UniqueKey(),
              create: (_) => SeasonalThemeCubit(
                clock: () => h.now,
                repository: FakeSeasonalThemeRepository(
                  config: SeasonalThemeConfig(
                    theme: SeasonalTheme.ramadan,
                    enabled: true,
                    start: DateTime(
                      today.year,
                      today.month,
                      today.day - ramadanDay + 1,
                    ),
                  ),
                ),
              ),
              child: app,
            ),
    );
  }

  Finder byKey(String key) => find.byKey(ValueKey(key));

  /// The page once its surahs are there.
  Future<void> openGoal(WidgetTester tester, {int? ramadanDay}) async {
    await open(tester, PrayerGoalPage.routeName, ramadanDay: ramadanDay);
    await pumpUntilFound(tester, byKey('prayer-105'));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  }

  testWidgets('the start: what it is, the eleven surahs, Al-Fatiha first', (
    tester,
  ) async {
    await create(tester);
    await openGoal(tester);
    expect(find.text('Ce que tu récites, tu le comprends'), findsOneWidget);
    expect(find.text('0 sourate acquise sur 11'), findsOneWidget);
    expect(find.text('À découvrir'), findsNWidgets(11));
    // Out of Ramadan nothing speaks of the month.
    expect(find.textContaining('Korité'), findsNothing);

    await tapAndSettle(
      tester,
      byKey('prayer-next'),
      until: find.text('Les étapes'),
    );
    expect(find.byType(MasteryPage), findsOneWidget);
    expect(find.text('Al-Fatiha'), findsOneWidget);
  });

  testWidgets('during Ramadan: the pace, then no hurry', (tester) async {
    await create(tester);
    await openGoal(tester, ramadanDay: 1);
    expect(
      find.text("D'ici la Korité, 2 versets par jour suffisent"),
      findsOneWidget,
    );
    await openGoal(tester, ramadanDay: 28);
    expect(find.text('Prends ton temps'), findsOneWidget);
    expect(find.textContaining('par jour'), findsNothing);
  });

  testWidgets('where each surah is', (tester) async {
    await create(
      tester,
      seed: () async {
        await learn(1);
        await learn(114);
        h.nextDay();
        await confirm(1);
        await learn(113);
        await h.masteryRepository.discover([KnowledgeKey.verse(112, 1)]);
      },
    );
    await openGoal(tester, ramadanDay: 3);
    expect(find.text('1 sourate acquise sur 11'), findsOneWidget);
    expect(find.text('18 versets sus sur 54'), findsOneWidget);
    Finder on(int surah, String text) =>
        find.descendant(of: byKey('prayer-$surah'), matching: find.text(text));
    expect(on(1, 'Acquise'), findsOneWidget);
    expect(on(114, 'À confirmer'), findsOneWidget);
    expect(on(113, 'Demain'), findsOneWidget);
    expect(on(112, '0 sur 4'), findsOneWidget);
    expect(on(111, 'À découvrir'), findsOneWidget);
    // What waits goes first. The rule was read: only the pace is left.
    expect(find.text('Continuer · An-Nas'), findsOneWidget);
    expect(find.text('Ce que tu récites, tu le comprends'), findsNothing);
    expect(find.textContaining('par jour'), findsOneWidget);
  });

  testWidgets('the tile: first during Ramadan, under the stories after', (
    tester,
  ) async {
    await create(tester);
    for (final day in [null, 5]) {
      await open(tester, QuizHomePage.routeName, ramadanDay: day);
      await pumpUntilFound(tester, byKey('home-prayer'));
      await tester.pump(const Duration(seconds: 1));
      final prayer = tester.getRect(byKey('home-prayer'));
      final stories = tester.getRect(byKey('home-recits'));
      expect(prayer.top < stories.top, day != null, reason: '$day');
      // The same room between the cards.
      expect(
        day == null ? prayer.top - stories.bottom : stories.top - prayer.bottom,
        tester.getRect(byKey('home-maitrise')).top -
            (day == null ? prayer.bottom : stories.bottom),
      );
      expect(tester.takeException(), isNull);
    }
    expect(find.text('0 / 11'), findsOneWidget);
    await tapAndSettle(
      tester,
      byKey('home-prayer'),
      until: byKey('prayer-next'),
    );
    expect(find.byType(PrayerGoalPage), findsOneWidget);
  });

  /// The last question of [surah], answered: its medal.
  Future<void> winLast(WidgetTester tester, int surah) async {
    await open(
      tester,
      MasteryGamePage.routeName,
      arguments: MasteryGameArguments.confirmation(surah),
    );
    await pumpUntilFound(tester, byKey('answer-0'));
    final session = (await tester.runAsync(
      () => h.startMastery.confirm(surah),
    ))!;
    final item = session.items[session.current!.itemIndex];
    await tapAndSettle(
      tester,
      byKey('answer-${item.correctIndex}'),
      until: byKey('mastery-continue'),
    );
    await tapAndSettle(
      tester,
      byKey('mastery-continue'),
      until: byKey('medal-share'),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  }

  testWidgets('a medal of the goal counts, and leads to the next surah', (
    tester,
  ) async {
    await create(
      tester,
      seed: () async {
        await learn(1);
        h.nextDay();
        await confirm(1, left: 1);
      },
    );
    await winLast(tester, 1);
    expect(find.text('Comprendre ma prière · 1 sur 11'), findsOneWidget);
    expect(byKey('medal-see-prayer'), findsNothing);
    expect(find.text('Sourate suivante · An-Nas'), findsOneWidget);
  });

  testWidgets('the eleventh: the goal is reached, to look at and to share', (
    tester,
  ) async {
    await create(
      tester,
      seed: () async {
        for (final surah in PrayerGoal.surahs) {
          await learn(surah);
        }
        h.nextDay();
        for (final surah in PrayerGoal.surahs) {
          await confirm(surah, left: surah == 105 ? 1 : 0);
        }
      },
    );
    await winLast(tester, 105);
    expect(find.text('Comprendre ma prière · 11 sur 11'), findsOneWidget);
    expect(find.textContaining("C'était la dernière"), findsOneWidget);
    expect(byKey('mastery-following'), findsNothing);

    await tapAndSettle(
      tester,
      byKey('medal-see-prayer'),
      until: byKey('prayer-share'),
    );
    expect(
      find.text('Tu connais le sens de ces onze sourates'),
      findsOneWidget,
    );
    expect(find.text('11 sourates acquises sur 11'), findsOneWidget);
    expect(find.text('Acquise'), findsNWidgets(11));
    expect(byKey('prayer-next'), findsNothing);

    await tapAndSettle(
      tester,
      byKey('prayer-share'),
      until: find.byType(MedalShareImage),
    );
    expect(find.text('Ma prière'), findsOneWidget);
    expect(find.byType(MedalCoin), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
