import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:wolof_quran/presentation/views/quiz/daily_question_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_achievements_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_calendar_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_figures_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';

import '../../support/quiz/performance_seed.dart';
import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  late QuizGameHarness h;

  setUpAll(() => initializeDateFormatting('fr'));

  Future<void> create(
    WidgetTester tester, {
    Set<String> games = const {'collection', 'defi', 'duel'},
    Future<void> Function()? seed,
  }) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates'],
        enabledGames: games,
      );
      await seed?.call();
      // Cached futures must start outside the fake clock.
      await h.services.quizHome();
      await h.services.resources();
    });
    addTearDown(() => tester.runAsync(h.dispose));
  }

  /// A few weeks of practice, on Monday 14 December.
  Future<void> seedAll() async {
    for (final back in [0, 1, 2, 4, 5, 6, 7, 8, 9, 30]) {
      final day = h.clock.today().addDays(-back);
      if (back.isEven) await h.seedDay(day);
      await h.seedAnswers(day, 3 + back);
      await h.database.db.rawInsert(
        'INSERT OR IGNORE INTO daily_activity (local_date) VALUES (?)',
        [day.toIso()],
      );
      if (back % 4 != 2) {
        await h.database.db.update(
          'daily_activity',
          {'quiz_answers': 3},
          where: 'local_date = ?',
          whereArgs: [day.toIso()],
        );
      }
    }
    var session = await h.startManche('m-musa-1');
    while (!session.isCompleted) {
      session = (await h.answer(session, correct: true)).session;
    }
    await h.seedCards(3);
    await h.seedChallenge(12);
    await h.seedDuel(scores: (30, 10));
  }

  void size(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> open(WidgetTester tester, Widget page, {double scale = 1}) =>
      tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: page,
          onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
        ),
      );

  Finder key(String value) => find.byKey(ValueKey(value));

  /// Lets what a page started end before the database closes.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('the streak pill opens the empty page, which starts a game', (
    tester,
  ) async {
    await create(tester);
    size(tester, const Size(390, 1400));
    await open(tester, QuizHomePage(services: h.services));
    await pumpUntilFound(tester, key('home-performance'));
    await tapAndSettle(
      tester,
      key('home-performance'),
      until: find.text("Ton premier jour t'attend"),
    );
    expect(find.text('0 / 18'), findsOneWidget);
    expect(find.text('0 / 114'), findsOneWidget);
    expect(find.text('Explorer'), findsNothing);
    await tapAndSettle(
      tester,
      key('perf-first-question'),
      until: find.byType(DailyQuestionPage),
    );
    await settle(tester);
  });

  testWidgets('the week line opens the page; the calendar, the badges and '
      'the figures', (tester) async {
    await create(tester, seed: seedAll);
    await tester.runAsync(() async {
      final badges = h.performance.badges;
      await badges.markAnnounced(await badges.toAnnounce());
    });
    size(tester, const Size(390, 2600));
    await open(tester, QuizHomePage(services: h.services));
    await pumpUntilFound(tester, key('home-week'));
    await tapAndSettle(
      tester,
      key('home-week'),
      until: find.text("jours d’affilée"),
    );
    // Friday 11 is a grace day: 9 days, not 10.
    expect(find.text('9'), findsOneWidget);
    expect(find.text('9 jours'), findsOneWidget);
    expect(find.text('1 / 7'), findsOneWidget);
    expect(find.text('14 – 20 décembre'), findsOneWidget);
    expect(find.text('Musa, 1 manche jouée'), findsOneWidget);
    expect(find.textContaining('0 médaille de récit'), findsOneWidget);

    await tapAndSettle(
      tester,
      key('perf-calendar'),
      until: key('perf-month-2026-12'),
    );
    expect(key('perf-day-2026-12-14-both'), findsOneWidget);
    expect(key('perf-day-2026-12-12-reading'), findsOneWidget);
    expect(key('perf-day-2026-12-13-quiz'), findsOneWidget);
    expect(key('perf-day-2026-12-11-grace'), findsOneWidget);
    expect(key('perf-day-2026-12-15-upcoming'), findsOneWidget);
    expect(find.textContaining('est encore disponible'), findsOneWidget);
    expect(
      find.bySemanticsLabel('vendredi 11 décembre, Jour de grâce'),
      findsOneWidget,
    );
    // November, from Sunday 1; nothing before.
    await tester.tap(key('perf-month-before'));
    await tester.pump();
    expect(find.text('Novembre 2026'), findsOneWidget);
    expect(key('perf-day-2026-11-14-reading'), findsOneWidget);
    expect(
      tester.getCenter(key('perf-day-2026-11-01-none')).dx,
      greaterThan(tester.getCenter(key('perf-day-2026-11-07-none')).dx),
    );
    expect(
      tester.widget<IconButton>(key('perf-month-before')).onPressed,
      isNull,
    );
    await tester.tap(key('perf-period-7'));
    await tester.pump();
    expect(find.text('8 déc.'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);

    await tapAndSettle(
      tester,
      key('perf-achievements'),
      until: key('perf-badge-une_semaine'),
    );
    expect(find.text('Obtenu le 14 décembre'), findsNWidgets(2));
    expect(find.text('3 sur 20'), findsOneWidget);
    expect(find.text('1 sur 5'), findsOneWidget);
    expect(find.text('Récit de Musa'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);

    await tapAndSettle(tester, key('perf-figures'), until: key('perf-percent'));
    expect(find.text('100 %'), findsOneWidget);
    expect(find.text('record du Défi 3 vies'), findsOneWidget);
    expect(find.text('duel gagné'), findsOneWidget);
    expect(find.text('avec ou sans objectif'), findsOneWidget);
    await tapAndSettle(
      tester,
      key('perf-my-reading'),
      until: find.text('route /reading-stats'),
    );
    await settle(tester);
  });

  testWidgets('left open on 31 December, back on 1 January: the new day and '
      'the new month', (tester) async {
    await create(
      tester,
      seed: () async {
        h.now = DateTime(2026, 12, 31, 23, 50);
        await h.readPage();
      },
    );
    size(tester, const Size(390, 1600));
    await open(tester, PerformanceCalendarPage(services: h.services));
    await pumpUntilFound(tester, key('perf-month-2026-12'));
    expect(key('perf-day-2026-12-31-reading'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    h.now = DateTime(2027, 1, 1, 8);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpUntilFound(tester, key('perf-month-2027-1'));
    expect(key('perf-day-2027-01-01-none'), findsOneWidget);
    expect(key('perf-day-2027-01-02-upcoming'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('a day of reading alone: no percentage', (tester) async {
    await create(tester, seed: () => h.readPage());
    await open(tester, PerformanceFiguresPage(services: h.services));
    await pumpUntilFound(tester, key('perf-percent'));
    expect(
      find.descendant(of: key('perf-percent'), matching: find.text('—')),
      findsOneWidget,
    );
    await settle(tester);
  });

  testWidgets('games switched off: no badge nor figure of theirs', (
    tester,
  ) async {
    await create(tester, games: {}, seed: seedAll);
    size(tester, const Size(390, 2600));
    await open(tester, PerformanceFiguresPage(services: h.services));
    await pumpUntilFound(tester, key('perf-percent'));
    for (final hidden in ['challenge', 'collection', 'duels']) {
      expect(key('perf-$hidden'), findsNothing);
    }
    await tester.pumpWidget(const SizedBox());
    await open(tester, PerformanceAchievementsPage(services: h.services));
    await pumpUntilFound(tester, key('perf-badge-un_mois'));
    expect(key('perf-badge-memoire_solide'), findsOneWidget);
    for (final hidden in ['defi_reussi', 'demi_collection', 'champion_duel']) {
      expect(key('perf-badge-$hidden'), findsNothing);
    }
    await settle(tester);
  });

  testWidgets('new badges: one sheet on the home, once, then the badges', (
    tester,
  ) async {
    await create(tester, seed: seedAll);
    size(tester, const Size(390, 1400));
    await open(tester, QuizHomePage(services: h.services));
    await pumpUntilFound(tester, key('badge-sheet'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('2 NOUVEAUX BADGES'), findsOneWidget);
    expect(find.text('Une semaine'), findsOneWidget);
    expect(find.text('Défi réussi'), findsOneWidget);
    await tapAndSettle(
      tester,
      key('badge-see'),
      until: find.byType(PerformanceAchievementsPage),
    );
    await pumpUntilFound(tester, key('perf-badge-un_mois'));
    await tester.pageBack();
    await settle(tester);
    expect(find.byType(QuizHomePage), findsOneWidget);
    expect(key('badge-sheet'), findsNothing);
    final rows = await tester.runAsync(
      () => h.database.db.query(QuizSchema.badges),
    );
    expect(rows!.every((row) => row['announced_at'] != null), isTrue);
  });

  testWidgets('a badge is never announced over another page', (tester) async {
    await create(tester);
    size(tester, const Size(390, 1400));
    await open(tester, QuizHomePage(services: h.services));
    await pumpUntilFound(tester, key('home-performance'));
    await settle(tester);
    await tapAndSettle(
      tester,
      key('daily-card'),
      until: find.byType(DailyQuestionPage),
    );
    await tester.runAsync(() => h.seedCards(20));
    // The app comes back to the foreground during the game.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(key('badge-sheet'), findsNothing);
    Navigator.of(tester.element(find.byType(DailyQuestionPage))).pop();
    await pumpUntilFound(tester, key('badge-sheet'));
    expect(find.text('NOUVEAU BADGE'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('320 wide, text twice as large: nothing overflows', (
    tester,
  ) async {
    await create(tester, seed: seedAll);
    size(tester, const Size(320, 640));
    Future<void> check(Widget page, Finder ready) async {
      await open(tester, page, scale: 2);
      await pumpUntilFound(tester, ready);
      final list = find.byType(Scrollable).first;
      for (var i = 0; i < 12; i++) {
        await tester.drag(list, const Offset(0, -500));
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(tester.takeException(), isNull);
      await settle(tester);
      await tester.pumpWidget(const SizedBox());
    }

    final title = find.text('Mes performances');
    await check(PerformancePage(services: h.services), title);
    await check(
      PerformanceCalendarPage(services: h.services),
      find.text('Mon calendrier'),
    );
    await check(
      PerformanceAchievementsPage(services: h.services),
      find.text('Mes réussites'),
    );
    await check(
      PerformanceFiguresPage(services: h.services),
      find.text('Tous mes chiffres'),
    );
    await open(tester, QuizHomePage(services: h.services), scale: 2);
    await pumpUntilFound(tester, key('badge-sheet'));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 wide, text twice as large, before the first day', (
    tester,
  ) async {
    await create(tester);
    size(tester, const Size(320, 640));
    await open(tester, PerformancePage(services: h.services), scale: 2);
    await pumpUntilFound(tester, find.text('Mes performances'));
    await tester.scrollUntilVisible(
      key('perf-first-question'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
    expect(h.clock.today(), const LocalDate(2026, 12, 14));
    await settle(tester);
  });
}
