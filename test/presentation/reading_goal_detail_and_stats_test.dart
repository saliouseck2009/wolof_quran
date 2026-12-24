import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/core/reading/reading_stats_calculator.dart';
import 'package:wolof_quran/domain/entities/reading_goal.dart';
import 'package:wolof_quran/domain/entities/reading_session.dart';
import 'package:wolof_quran/domain/entities/reading_validation.dart';
import 'package:wolof_quran/domain/repositories/free_reading_repository.dart';
import 'package:wolof_quran/domain/repositories/reading_goal_repository.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/cubits/reading_goals_cubit.dart';
import 'package:wolof_quran/presentation/views/reading_goal_detail_page.dart';
import 'package:wolof_quran/presentation/views/reading_stats_page.dart';
import 'package:wolof_quran/service_locator.dart';

import '../support/fake_free_reading_repository.dart';

class _FakeRepository implements ReadingGoalRepository {
  final Map<String, ReadingGoal> goals = {};
  final Map<String, Map<int, DateTime>> pages = {};
  final List<ReadingValidation> journal = [];
  final List<ReadingSession> sessions = [];
  String? activeGoalId;

  @override
  Future<List<ReadingGoal>> getGoals() async => goals.values.toList();

  @override
  Future<ReadingGoal?> getGoal(String id) async => goals[id];

  @override
  Future<void> saveGoal(ReadingGoal goal) async => goals[goal.id] = goal;

  @override
  Future<void> deleteGoal(String id) async => goals.remove(id);

  @override
  Future<Map<int, DateTime>> getValidatedPages(String goalId) async =>
      Map.of(pages[goalId] ?? {});

  @override
  Future<Map<String, Map<int, DateTime>>> getAllValidatedPages() async => {
    for (final e in pages.entries) e.key: Map.of(e.value),
  };

  @override
  Future<ReadingValidation?> validatePages({
    required String goalId,
    required List<int> pages,
    required ReadingValidationSource source,
    required ReadingValidationAction action,
    int? fromPage,
    int? toPage,
  }) async => null;

  @override
  Future<ReadingValidation?> unmarkPages({
    required String goalId,
    required List<int> pages,
  }) async => null;

  @override
  Future<List<ReadingValidation>> getValidations(String goalId) async =>
      journal.where((v) => v.goalId == goalId).toList();

  @override
  Future<void> undoValidation(String validationId) async {
    final index = journal.indexWhere((v) => v.id == validationId);
    if (index < 0) return;
    final validation = journal.removeAt(index);
    validation.pages.forEach(pages[validation.goalId]!.remove);
  }

  @override
  Future<void> saveSession(ReadingSession session) async =>
      sessions.add(session);

  @override
  Future<List<ReadingSession>> getSessions(String goalId) async => sessions;

  @override
  Future<List<ReadingSession>> getAllSessions() async => sessions;

  @override
  Future<String?> getActiveGoalId() async => activeGoalId;

  @override
  Future<void> setActiveGoalId(String? goalId) async => activeGoalId = goalId;
}

Widget _wrap(
  ReadingGoalsCubit cubit,
  Widget child, {
  Locale locale = const Locale('fr'),
}) {
  return BlocProvider.value(
    value: cubit,
    child: MaterialApp(
      locale: locale,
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
  const today = LocalDate(2026, 3, 5);
  final now = DateTime(2026, 3, 5, 9);

  ReadingGoal goal(String id, String name) => ReadingGoal(
    id: id,
    name: name,
    status: ReadingGoalStatus.active,
    startPage: 1,
    totalPages: 604,
    startDate: const LocalDate(2026, 3, 1),
    endDate: const LocalDate(2026, 3, 30),
    createdAt: now,
    updatedAt: now,
  );

  late _FakeRepository repository;
  late FakeFreeReadingRepository freeReading;

  setUp(() {
    repository = _FakeRepository();
    freeReading = FakeFreeReadingRepository();
    if (locator.isRegistered<FreeReadingRepository>()) {
      locator.unregister<FreeReadingRepository>();
    }
    locator.registerLazySingleton<FreeReadingRepository>(() => freeReading);
    if (locator.isRegistered<ReadingGoalRepository>()) {
      locator.unregister<ReadingGoalRepository>();
    }
    locator.registerLazySingleton<ReadingGoalRepository>(() => repository);
  });

  tearDown(() {
    locator.unregister<ReadingGoalRepository>();
  });

  group('ReadingGoalDetailPage', () {
    testWidgets('shows progress, gaps, history and journal with undo', (
      tester,
    ) async {
      repository
        ..goals['g1'] = goal('g1', 'Khatm Ramadan')
        ..pages['g1'] = {for (var p = 1; p <= 10; p++) p: now, 15: now}
        ..journal.add(
          ReadingValidation(
            id: 'v1',
            goalId: 'g1',
            createdAt: now,
            source: ReadingValidationSource.manual,
            action: ReadingValidationAction.page,
            fromPage: 15,
            toPage: 15,
            pages: const [15],
          ),
        );
      final cubit = ReadingGoalsCubit(
        repository: repository,
        today: () => today,
        totalPages: 604,
      );
      addTearDown(cubit.close);
      await cubit.load();

      // Tall viewport so every section of the lazy list is built.
      tester.view.physicalSize = const Size(1200, 6000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(cubit, const ReadingGoalDetailPage(goalId: 'g1')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Khatm Ramadan'), findsOneWidget);
      expect(find.text('11 pages lues sur 604'), findsOneWidget);
      expect(
        find.text('Progression continue jusqu\'à la page 10'),
        findsOneWidget,
      );
      expect(find.text('Pages 11–14'), findsOneWidget);
      expect(find.text('Historique de lecture'), findsOneWidget);
      expect(find.text('Annuler'), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();

      expect(repository.journal, isEmpty);
      expect(cubit.state.progressOf('g1')!.metrics.validatedCount, 10);
      expect(find.text('Aucune validation pour le moment.'), findsOneWidget);
    });
  });

  group('ReadingGoalDetailPage layout', () {
    Future<void> pumpDetail(WidgetTester tester, Size size) async {
      repository
        ..goals['g1'] = goal('g1', 'Khatm Ramadan')
        ..pages['g1'] = {for (var p = 1; p <= 10; p++) p: now};
      final cubit = ReadingGoalsCubit(
        repository: repository,
        today: () => today,
        totalPages: 604,
      );
      addTearDown(cubit.close);
      await cubit.load();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _wrap(cubit, const ReadingGoalDetailPage(goalId: 'g1')),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a phone stacks the sections in one column', (tester) async {
      await pumpDetail(tester, const Size(390, 6000));

      final progress = tester.getRect(find.text('10 pages lues sur 604'));
      final pages = tester.getRect(find.text('Pages'));
      expect(pages.top, greaterThan(progress.bottom));
      expect(pages.left, 16);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tablet in portrait keeps one centred column', (
      tester,
    ) async {
      await pumpDetail(tester, const Size(820, 6000));

      final progress = tester.getRect(find.text('10 pages lues sur 604'));
      final pages = tester.getRect(find.text('Pages'));
      expect(pages.top, greaterThan(progress.bottom));
      expect(pages.left, (820 - 640) / 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tablet in landscape puts the pages beside the summary', (
      tester,
    ) async {
      await pumpDetail(tester, const Size(1180, 2000));

      final progress = tester.getRect(find.text('10 pages lues sur 604'));
      final pages = tester.getRect(find.text('Pages'));
      expect(pages.left, greaterThan(1180 / 2));
      expect(pages.top, lessThan(progress.bottom));
      expect(tester.takeException(), isNull);
    });
  });

  group('ReadingStatsPage', () {
    testWidgets('shows an empty state without any page read', (tester) async {
      final cubit = ReadingGoalsCubit(
        repository: repository,
        today: () => today,
        totalPages: 604,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await tester.pumpWidget(
        _wrap(cubit, ReadingStatsPage(today: () => today)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ma lecture'), findsOneWidget);
      expect(find.textContaining('vos performances'), findsOneWidget);
    });

    testWidgets('shows totals, streak and per-goal split', (tester) async {
      repository
        ..goals['g1'] = goal('g1', 'Khatm A')
        ..goals['g2'] = goal('g2', 'Khatm B')
        ..pages['g1'] = {
          for (var p = 1; p <= 20; p++) p: DateTime(2026, 3, 4, 10),
          for (var p = 21; p <= 30; p++) p: now,
        }
        ..pages['g2'] = {for (var p = 1; p <= 5; p++) p: now};
      final cubit = ReadingGoalsCubit(
        repository: repository,
        today: () => today,
        totalPages: 604,
      );
      addTearDown(cubit.close);
      await cubit.load();

      tester.view.physicalSize = const Size(1200, 6000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(cubit, ReadingStatsPage(today: () => today)),
      );
      await tester.pumpAndSettle();

      expect(find.text('35'), findsOneWidget); // pages read
      expect(find.text('Pages lues'), findsOneWidget);
      expect(find.text('2 jours'), findsWidgets); // current and best streak

      expect(find.text('Khatm A'), findsOneWidget);
      expect(find.text('Khatm B'), findsOneWidget);
      expect(find.text('Pages par jour'), findsOneWidget);
      expect(find.text('15 dans vos objectifs'), findsOneWidget); // today
      expect(find.text('Lecture libre'), findsNothing);
    });

    Future<void> openStats(
      WidgetTester tester,
      Size size, {
      Locale locale = const Locale('fr'),
    }) async {
      final cubit = ReadingGoalsCubit(
        repository: repository,
        today: () => today,
        totalPages: 604,
      );
      addTearDown(cubit.close);
      await cubit.load();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _wrap(cubit, ReadingStatsPage(today: () => today), locale: locale),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('free reading alone: figures, and no empty goals', (
      tester,
    ) async {
      await freeReading.add(
        today,
        page: 50,
        active: const Duration(minutes: 3),
      );
      await freeReading.add(today.addDays(-1), page: 49);
      await openStats(tester, const Size(1200, 6000));

      expect(find.text('1 page'), findsOneWidget);
      expect(find.text('1 en lecture libre'), findsOneWidget);
      expect(find.text('3 min'), findsOneWidget);
      expect(find.text('Par objectif'), findsNothing);
      // One source: no legend.
      expect(find.text('Objectifs'), findsNothing);
    });

    testWidgets('in Arabic, the bars run the same way as their dates', (
      tester,
    ) async {
      await freeReading.add(today, page: 50);
      for (final (locale, first) in [
        (const Locale('fr'), today.addDays(-29)),
        (const Locale('ar'), today),
      ]) {
        await openStats(tester, const Size(390, 1600), locale: locale);
        final chart = tester.widget<CustomPaint>(
          find.byWidgetPredicate(
            (w) => w is CustomPaint && '${w.painter}'.contains('_BarsPainter'),
          ),
        );
        // The bar painted on the left, and the date written under it.
        final days = (chart.painter! as dynamic).days as List<DayPages>;
        expect(days.first.day, first);
        final label = DateFormat.MMMd('$locale').format(first.toDateTime());
        expect(tester.getCenter(find.text(label)).dx, lessThan(390 / 2));
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('goals and free reading are told apart', (tester) async {
      repository
        ..goals['g1'] = goal('g1', 'Khatm A')
        ..pages['g1'] = {for (var p = 1; p <= 4; p++) p: now};
      await freeReading.add(today, page: 4);
      await freeReading.add(today, page: 90);
      await openStats(tester, const Size(360, 3000));

      // Page 4 already counts in the goal.
      expect(find.text('5 pages'), findsOneWidget);
      expect(
        find.text('4 dans vos objectifs · 1 en lecture libre'),
        findsOneWidget,
      );
      expect(find.text('Objectifs'), findsOneWidget);
      expect(find.text('Lecture libre'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
