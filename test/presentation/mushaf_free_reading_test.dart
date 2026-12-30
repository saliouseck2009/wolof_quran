import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/navigation/route_observers.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/datasources/reading_preferences_data_source.dart';
import 'package:wolof_quran/domain/entities/bookmark.dart';
import 'package:wolof_quran/domain/entities/reading_goal.dart';
import 'package:wolof_quran/domain/repositories/bookmark_repository.dart';
import 'package:wolof_quran/domain/usecases/practice_activity_usecases.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/blocs/mushaf/mushaf_bloc.dart';
import 'package:wolof_quran/presentation/blocs/mushaf/mushaf_event.dart';
import 'package:wolof_quran/presentation/cubits/free_reading_cubit.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/cubits/reading_goals_cubit.dart';
import 'package:wolof_quran/presentation/views/mushaf_page.dart';
import 'package:wolof_quran/presentation/widgets/mushaf/mushaf_page_view.dart';
import 'package:wolof_quran/service_locator.dart';

import '../support/fake_free_reading_repository.dart';
import '../support/fake_reading_goal_repository.dart';

class _NoBookmarks extends Fake implements BookmarkRepository {
  @override
  Future<List<BookmarkedAyah>> getAllBookmarks() async => const [];
}

class _NoPractice extends Fake implements RecordReadingPageUseCase {
  @override
  Future<void> call() async {}
}

/// The whole Mushaf page over fakes, with time driven by `pump`.
void main() {
  const today = LocalDate(2026, 12, 24);
  late FakeReadingGoalRepository goals;
  late FakeFreeReadingRepository free;
  late ReadingGoalsCubit goalsCubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'mushaf_long_press_hint_seen': true,
      'reading_goals_hint_seen': true,
    });
    await locator.reset();
    locator
      ..registerSingleton<BookmarkRepository>(_NoBookmarks())
      ..registerSingleton<RecordReadingPageUseCase>(_NoPractice())
      ..registerSingleton(ReadingPreferencesDataSource());
    goals = FakeReadingGoalRepository();
    free = FakeFreeReadingRepository();
  });
  tearDown(() => locator.reset());

  ReadingGoal goal(String id) => ReadingGoal(
    id: id,
    name: 'Khatm',
    status: ReadingGoalStatus.active,
    startPage: 1,
    totalPages: 604,
    startDate: today,
    endDate: today.addDays(29),
    createdAt: DateTime(2026, 12, 24, 9),
    updatedAt: DateTime(2026, 12, 24, 9),
  );

  Future<void> open(WidgetTester tester, {int page = 50}) async {
    // The screen lock of the phone.
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi'
      '.toggle',
      (_) async => const StandardMessageCodec().encodeMessage([null]),
    );
    goalsCubit = ReadingGoalsCubit(repository: goals, today: () => today);
    addTearDown(goalsCubit.close);
    await goalsCubit.load();
    final freeReading = FreeReadingCubit(repository: free, today: () => today);
    addTearDown(freeReading.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: goalsCubit),
          BlocProvider.value(value: freeReading),
          BlocProvider(create: (_) => QuranSettingsCubit()),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          navigatorObservers: [modalRouteObserver],
          home: MushafPage(initialPage: page),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> stay(WidgetTester tester, int seconds) =>
      tester.pump(Duration(seconds: seconds));

  Future<void> turnTo(WidgetTester tester, int page) async {
    tester
        .element(find.byType(MushafPageView))
        .read<MushafBloc>()
        .add(MushafNavigateToPage(page));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('without a goal, the pages read count for the day', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Lecture libre'), findsOneWidget);
    expect(find.textContaining("aujourd'hui"), findsNothing);

    await stay(tester, 40);
    await turnTo(tester, 51);
    expect(find.text("1 page aujourd'hui"), findsOneWidget);

    // Only leafed through: neither counted nor pointed out.
    await stay(tester, 8);
    await turnTo(tester, 52);
    expect(find.byType(SnackBar), findsNothing);

    // Leaving the page counts the one on screen.
    await stay(tester, 35);
    await close(tester);
    expect(free.stored[today]!.pages, {50, 52});
    expect(free.stored[today]!.active.inSeconds, inInclusiveRange(83, 87));
    expect(goals.sessions, isEmpty);
  });

  testWidgets('the page number opens another page', (tester) async {
    await open(tester);
    expect(
      tester.getSize(find.byTooltip('Aller à la page')).height,
      greaterThan(30),
    );
    await tester.tap(find.text('Page 50'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // The keyboard leaves the page as it is: each size is drawn again.
    final size = tester.getSize(find.byType(MushafPageView));
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    addTearDown(tester.view.reset);
    await tester.pump();
    expect(tester.getSize(find.byType(MushafPageView)), size);

    await tester.enterText(find.byType(TextField), '300');
    await tester.tap(find.text('Aller'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.text('Page 300'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the app put aside keeps what was read so far', (tester) async {
    await open(tester);
    await stay(tester, 45);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(minutes: 10));
    expect(free.stored[today]!.pages, {50});
    expect(free.stored[today]!.active.inSeconds, inInclusiveRange(45, 46));

    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await close(tester);
  });

  testWidgets('marked by hand, then taken back, from the reading sheet', (
    tester,
  ) async {
    await open(tester);
    Future<void> choose(String action) async {
      await tester.tap(find.byTooltip('Lecture'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }

    await choose('Marquer cette page comme lue');
    expect(free.stored[today]!.pages, {50});
    expect(find.text('Page 50 marquée comme lue'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);

    await choose('Retirer la validation');
    expect(free.stored, isEmpty);
    await close(tester);
  });

  testWidgets('following a goal: free time stays out of its session', (
    tester,
  ) async {
    goals.goals['g1'] = goal('g1');
    await open(tester);
    await stay(tester, 40);
    await turnTo(tester, 51);

    await goalsCubit.setActiveGoal('g1');
    await tester.pump();
    await stay(tester, 60);
    await close(tester);

    expect(free.stored[today]!.pages, {50});
    expect(free.stored[today]!.active.inSeconds, inInclusiveRange(40, 42));
    final session = goals.sessions.single;
    expect(session.goalId, 'g1');
    expect(session.activeDuration.inSeconds, inInclusiveRange(59, 62));
  });

  testWidgets('back to free reading: the time of the goal stays in it', (
    tester,
  ) async {
    goals
      ..goals['g1'] = goal('g1')
      ..activeGoalId = 'g1';
    await open(tester);
    await stay(tester, 50);
    await goalsCubit.setActiveGoal(null);
    await tester.pump();
    await stay(tester, 35);
    await close(tester);

    expect(goals.sessions.single.activeDuration.inSeconds, closeTo(50, 2));
    expect(free.stored[today]!.pages, {50});
    expect(free.stored[today]!.active.inSeconds, closeTo(35, 2));
  });
}
