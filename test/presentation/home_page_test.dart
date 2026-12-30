import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/config/theme/seasonal_theme.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/usecases/quiz/daily_question_usecases.dart';
import 'package:wolof_quran/presentation/cubits/daily_inspiration_cubit.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/views/quiz/daily_question_page.dart';
import 'package:wolof_quran/presentation/views/quiz/prayer_goal_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_entry_page.dart';
import 'package:wolof_quran/presentation/widgets/daily_inspiration_card.dart';
import 'package:wolof_quran/presentation/widgets/home_actions_grid.dart';
import 'package:wolof_quran/presentation/widgets/home_header.dart';
import 'package:wolof_quran/presentation/widgets/home_today_card.dart';
import 'package:wolof_quran/presentation/widgets/quiz/home_daily_question_card.dart';
import 'package:wolof_quran/presentation/widgets/reading_goals/home_reading_card.dart';
import 'package:wolof_quran/presentation/widgets/reminder_home_entry.dart';
import 'package:wolof_quran/presentation/widgets/seasonal/moon_phase_progress.dart';
import 'package:wolof_quran/presentation/widgets/seasonal/ramadan_banner.dart';

import '../support/home_page_harness.dart';

void main() {
  late HomePageHarness home;

  setUp(() => home = HomePageHarness());

  void useScreen(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> goBack(WidgetTester tester) async {
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
  }

  testWidgets('a phone stacks the reading, the menu, then today', (
    tester,
  ) async {
    useScreen(tester, const Size(390, 844));
    home.addGoal();
    await home.pump(tester);

    final tops = [
      for (final finder in [
        find.byType(HomeHeader),
        find.byType(HomeReadingCard),
        find.byType(HomeActionsGrid),
        find.text("Aujourd'hui"),
        find.byType(HomeDailyQuestionCard),
        find.byType(ReminderHomeEntry),
      ])
        tester.getTopLeft(finder).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('Page 294 · Khatm 1'), findsOneWidget);
    // Everything is seen without scrolling.
    expect(
      tester.getBottomLeft(find.byType(ReminderHomeEntry)).dy,
      lessThan(844),
    );
    expect(find.byType(RamadanBanner), findsNothing);
  });

  testWidgets('a tablet in landscape puts today beside the rest', (
    tester,
  ) async {
    useScreen(tester, const Size(1180, 820));
    home.addGoal();
    await home.pump(tester);

    final reading = tester.getRect(find.byType(HomeReadingCard));
    final menu = tester.getRect(find.byType(HomeActionsGrid));
    final today = tester.getRect(find.text("Aujourd'hui"));
    expect(menu.left, reading.left);
    expect(menu.top, greaterThan(reading.bottom));
    expect(today.left, greaterThan(reading.right));
    expect(today.top, reading.top);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the page read last is up to date after the mushaf', (
    tester,
  ) async {
    await home.pump(tester, lastPage: 294);
    expect(find.text('Page 294 · Lecture libre'), findsOneWidget);

    await tester.tap(find.text('Reprendre'));
    await tester.pumpAndSettle();
    expect(find.text('page /mushaf'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('mushaf_last_read_page', 300);
    await goBack(tester);

    expect(find.text('Page 300 · Lecture libre'), findsOneWidget);
  });

  testWidgets('the question of the day opens through the quiz, then is done', (
    tester,
  ) async {
    useScreen(tester, const Size(390, 844));
    home.addGoal();
    await home.pump(tester);
    expect(find.text("Une nouvelle question t'attend"), findsOneWidget);

    await tester.tap(find.text('Question du jour'));
    await tester.pumpAndSettle();
    final route = home.opened.single;
    expect(route.name, QuizEntryPage.routeName);
    expect(
      (route.arguments! as QuizEntryArguments).openAfter,
      DailyQuestionPage.routeName,
    );

    home.dailyQuestion.status = DailyQuestionStatus.done;
    await goBack(tester);

    expect(find.text("C'est fait pour aujourd'hui"), findsOneWidget);
    expect(find.text("Une nouvelle question t'attend"), findsNothing);
  });

  testWidgets('a question switched off in the rules is not shown', (
    tester,
  ) async {
    home.dailyQuestion.status = DailyQuestionStatus.unavailable;
    await home.pump(tester);

    expect(find.text('Question du jour'), findsNothing);
  });

  testWidgets('the reminder opens the reminders', (tester) async {
    useScreen(tester, const Size(390, 844));
    await home.pump(tester);

    expect(find.byType(DailyInspirationCard), findsNothing);
    await tester.tap(find.text('Ton rappel du jour'));
    await tester.pumpAndSettle();

    expect(home.opened.single.name, '/reminder-feed');
  });

  testWidgets(
    'without a reminder the verse of the day comes after the question',
    (tester) async {
      useScreen(tester, const Size(390, 1200));
      await home.pump(tester, reminders: const []);

      expect(find.byType(DailyInspirationCard), findsOneWidget);
      expect(find.text('Ton rappel du jour'), findsNothing);
      final question = tester.getRect(find.byType(HomeTodayCard));
      final verse = tester.getRect(find.byType(DailyInspirationCard));
      expect(verse.top, question.bottom + 10);
    },
  );

  testWidgets('the verse of the day follows the saved translation', (
    tester,
  ) async {
    useScreen(tester, const Size(390, 1200));
    // The settings are read after the home is built, before the card shows.
    await home.pump(tester, reminders: const [], savedTranslation: 1);

    final context = tester.element(find.byType(DailyInspirationCard));
    final settings = context.read<QuranSettingsCubit>();
    final verse = context.read<DailyInspirationCubit>();
    void expectTranslation(quran.Translation translation) {
      final shown = verse.state as DailyInspirationLoaded;
      expect(shown.currentTranslation, translation);
      final text = quran.getVerseTranslation(
        shown.surahNumber,
        shown.verseNumber,
        translation: translation,
      );
      expect(find.text(text), findsOneWidget);
    }

    expectTranslation(quran.Translation.enSaheeh);

    settings.updateTranslation(quran.Translation.frHamidullah);
    await tester.pumpAndSettle();
    expectTranslation(quran.Translation.frHamidullah);
  });

  testWidgets('Ramadan adds its banner and fills a moon', (tester) async {
    useScreen(tester, const Size(390, 1400));
    home.addGoal();
    await home.pump(tester, season: SeasonalTheme.ramadan);

    expect(find.byType(RamadanBanner), findsOneWidget);
    expect(find.byType(MoonPhaseProgress), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('Ramadan adds the goal of the prayer, until it is reached', (
    tester,
  ) async {
    useScreen(tester, const Size(390, 1600));
    await home.pump(tester);
    expect(find.text('Comprendre ma prière'), findsNothing);

    await home.pump(tester, season: SeasonalTheme.ramadan);
    expect(
      find.text("Le sens d'Al-Fatiha et des dix dernières sourates"),
      findsOneWidget,
    );
    await tester.tap(find.text('Comprendre ma prière'));
    await tester.pumpAndSettle();
    final route = home.opened.single;
    expect(route.name, QuizEntryPage.routeName);
    expect(
      (route.arguments! as QuizEntryArguments).openAfter,
      PrayerGoalPage.routeName,
    );

    home.prayer.earned = 4;
    await goBack(tester);
    expect(find.text('4 sourates acquises sur 11'), findsOneWidget);

    for (final gone in [11, null]) {
      home.prayer.earned = gone;
      await tester.pumpWidget(const SizedBox());
      await home.pump(tester, season: SeasonalTheme.ramadan);
      expect(find.text('Comprendre ma prière'), findsNothing, reason: '$gone');
      expect(find.text('Question du jour'), findsOneWidget);
    }
  });

  group('fits', () {
    for (final (name, size, textScale) in [
      ('a small phone', const Size(320, 568), 1.0),
      ('a small phone with a text twice as big', const Size(320, 568), 2.0),
      ('a phone on its side', const Size(844, 390), 1.0),
      ('a tablet in portrait', const Size(820, 1180), 1.0),
      ('a tablet with a big text', const Size(1180, 820), 2.0),
    ]) {
      for (final locale in ['fr', 'en', 'ar']) {
        for (final withGoal in [true, false]) {
          testWidgets('$name, $locale, goal: $withGoal', (tester) async {
            useScreen(tester, size);
            if (withGoal) home.addGoal(name: 'Khatm de la famille');
            await home.pump(
              tester,
              locale: locale,
              textScale: textScale,
              lastPage: 294,
              brightness: withGoal ? Brightness.light : Brightness.dark,
            );
            expect(tester.takeException(), isNull);

            // The end of the page too: it is built while scrolling.
            await tester.drag(
              find.byType(CustomScrollView),
              const Offset(0, -2000),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
}
