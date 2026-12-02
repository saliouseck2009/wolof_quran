import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/config/theme/seasonal_theme.dart';
import 'package:wolof_quran/core/config/theme/theme.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/domain/entities/reading_goal.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/cubits/reading_goals_cubit.dart';
import 'package:wolof_quran/presentation/views/reading_goals_page.dart';
import 'package:wolof_quran/presentation/widgets/reading_goals/home_reading_card.dart';
import 'package:wolof_quran/presentation/widgets/seasonal/moon_phase_progress.dart';

import '../support/fake_reading_goal_repository.dart';

Widget _wrap(ReadingGoalsCubit cubit, Widget child, {ThemeData? theme}) {
  return BlocProvider.value(
    value: cubit,
    child: MaterialApp(
      theme: theme,
      locale: const Locale('fr'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fr'), Locale('en'), Locale('ar')],
      home: child,
    ),
  );
}

void main() {
  const today = LocalDate(2026, 3, 1);
  final now = DateTime(2026, 3, 1, 9);

  ReadingGoal goal(String id, String name) => ReadingGoal(
    id: id,
    name: name,
    status: ReadingGoalStatus.active,
    startPage: 1,
    totalPages: 604,
    startDate: today,
    endDate: today.addDays(29),
    createdAt: now,
    updatedAt: now,
  );

  group('HomeReadingCard', () {
    testWidgets('invites to create a goal when none exists', (tester) async {
      final cubit = ReadingGoalsCubit(
        repository: FakeReadingGoalRepository(),
        today: () => today,
        totalPages: 604,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await tester.pumpWidget(
        _wrap(cubit, const Scaffold(body: HomeReadingCard())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Planifiez votre lecture du Coran'), findsOneWidget);
      expect(find.text('Créer un objectif'), findsOneWidget);
    });

    testWidgets('shows the followed goal with today\'s quota', (tester) async {
      final repository = FakeReadingGoalRepository()
        ..goals['g1'] = goal('g1', 'Khatm Ramadan')
        ..pages['g1'] = {for (var p = 1; p <= 10; p++) p: now}
        ..activeGoalId = 'g1';
      final cubit = ReadingGoalsCubit(
        repository: repository,
        today: () => today,
        totalPages: 604,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await tester.pumpWidget(
        _wrap(cubit, const Scaffold(body: HomeReadingCard())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Khatm Ramadan'), findsOneWidget);
      expect(find.text('1 %'), findsOneWidget);
      // Target 21, read 10 → 11 left.
      expect(find.text('11 pages aujourd\'hui'), findsOneWidget);
      expect(find.text('Page 11'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(MoonPhaseProgress), findsNothing);
    });

    testWidgets('fills a moon instead of the ring during Ramadan', (
      tester,
    ) async {
      final repository = FakeReadingGoalRepository()
        ..goals['g1'] = goal('g1', 'Khatm Ramadan')
        ..pages['g1'] = {for (var p = 1; p <= 302; p++) p: now}
        ..activeGoalId = 'g1';
      final cubit = ReadingGoalsCubit(
        repository: repository,
        today: () => today,
        totalPages: 604,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await tester.pumpWidget(
        _wrap(
          cubit,
          const Scaffold(body: HomeReadingCard()),
          theme: const MaterialTheme(season: SeasonalTheme.ramadan).light(),
        ),
      );
      await tester.pumpAndSettle();

      final moon = tester.widget<MoonPhaseProgress>(
        find.byType(MoonPhaseProgress),
      );
      expect(moon.fraction, 0.5);
      // It carries the same localized percent as the ring.
      expect(moon.label, startsWith('50'));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      // The rest of the strip does not change.
      expect(find.text('Khatm Ramadan'), findsOneWidget);
      expect(find.text('Page 303'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('ReadingGoalsPage', () {
    testWidgets('lays goal cards out in two columns on a tablet', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1180, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = FakeReadingGoalRepository()
        ..goals['a'] = goal('a', 'Premier')
        ..goals['b'] = goal('b', 'Deuxième')
        ..goals['c'] = goal('c', 'Troisième')
        ..activeGoalId = 'a';
      final cubit = ReadingGoalsCubit(
        repository: repository,
        today: () => today,
        totalPages: 604,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await tester.pumpWidget(_wrap(cubit, const ReadingGoalsPage()));
      await tester.pumpAndSettle();

      final first = tester.getRect(find.byKey(const ValueKey('a')));
      final second = tester.getRect(find.byKey(const ValueKey('b')));
      final third = tester.getRect(find.byKey(const ValueKey('c')));
      expect(second.top, first.top);
      expect(second.left, first.right + 12);
      expect(second.width, first.width);
      expect(third.left, first.left);
      expect(third.top, greaterThan(first.top));
      expect(tester.takeException(), isNull);
    });

    testWidgets('lists goals by phase with their status', (tester) async {
      final repository = FakeReadingGoalRepository()
        ..goals['a'] = goal('a', 'Actif')
        ..goals['b'] = goal(
          'b',
          'Futur',
        ).copyWith(startDate: today.addDays(3), endDate: today.addDays(32))
        ..goals['c'] = goal(
          'c',
          'Fini',
        ).copyWith(status: ReadingGoalStatus.completed, completedAt: now)
        ..activeGoalId = 'a';
      final cubit = ReadingGoalsCubit(
        repository: repository,
        today: () => today,
        totalPages: 604,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await tester.pumpWidget(_wrap(cubit, const ReadingGoalsPage()));
      await tester.pumpAndSettle();

      expect(find.text('Actif'), findsWidgets);
      expect(find.text('Suivi dans le Mushaf'), findsOneWidget);
      expect(find.text('Futur'), findsNothing);
      expect(find.text('Reprendre à la page 1'), findsOneWidget);

      await tester.tap(find.text('Planifiés (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Futur'), findsOneWidget);
      expect(find.text('Planifié'), findsOneWidget);

      await tester.tap(find.text('Terminés (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Fini'), findsOneWidget);
      expect(find.text('Terminé'), findsOneWidget);
      expect(find.text('Dupliquer l\'objectif'), findsOneWidget);
    });

    testWidgets('shows the empty state without goals', (tester) async {
      final cubit = ReadingGoalsCubit(
        repository: FakeReadingGoalRepository(),
        today: () => today,
        totalPages: 604,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await tester.pumpWidget(_wrap(cubit, const ReadingGoalsPage()));
      await tester.pumpAndSettle();

      expect(find.text('Aucun objectif de lecture'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
    });
  });
}
