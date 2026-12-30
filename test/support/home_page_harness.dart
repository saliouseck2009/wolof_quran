import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/config/theme/seasonal_theme.dart';
import 'package:wolof_quran/core/config/theme/theme.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/domain/entities/bookmark.dart';
import 'package:wolof_quran/domain/entities/reading_goal.dart';
import 'package:wolof_quran/domain/entities/reminders/reminder_card.dart';
import 'package:wolof_quran/domain/repositories/bookmark_repository.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_rules_repository.dart';
import 'package:wolof_quran/domain/repositories/reminder_repository.dart';
import 'package:wolof_quran/domain/usecases/quiz/daily_question_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/prayer_goal_usecases.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/cubits/audio_management_cubit.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/cubits/reading_goals_cubit.dart';
import 'package:wolof_quran/presentation/cubits/seasonal_theme_cubit.dart';
import 'package:wolof_quran/presentation/views/home_page.dart';
import 'package:wolof_quran/service_locator.dart';

import 'fake_reading_goal_repository.dart';
import 'fake_seasonal_theme_repository.dart';
import 'reminders/reminder_fakes.dart';

class _NoBookmarks extends Fake implements BookmarkRepository {
  @override
  Future<List<BookmarkedAyah>> getAllBookmarks() async => const [];
}

class _IdleAudio extends Cubit<AudioManagementState>
    implements AudioManagementCubit {
  _IdleAudio() : super(AudioManagementInitial());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeDailyQuestionStatus implements LoadDailyQuestionStatusUseCase {
  DailyQuestionStatus status = DailyQuestionStatus.waiting;

  @override
  Future<DailyQuestionStatus> call() async => status;
}

class FakePrayerSurahs implements CountPrayerSurahsUseCase {
  /// Null: the goal is closed.
  int? earned = 0;

  @override
  Future<int?> call() async => earned;
}

/// The whole home page over fakes. Pages opened from it are placeholders
/// showing their route name.
class HomePageHarness {
  static const today = LocalDate(2026, 12, 23);
  static final _now = DateTime(2026, 12, 23, 9);

  final dailyQuestion = FakeDailyQuestionStatus();
  final prayer = FakePrayerSurahs();
  final goals = FakeReadingGoalRepository();
  final opened = <RouteSettings>[];

  /// A khatm read up to the page before [nextPage].
  void addGoal({int nextPage = 294, String name = 'Khatm 1'}) {
    goals
      ..goals['g'] = ReadingGoal(
        id: 'g',
        name: name,
        status: ReadingGoalStatus.active,
        startPage: 1,
        totalPages: 604,
        startDate: today,
        endDate: today.addDays(29),
        createdAt: _now,
        updatedAt: _now,
      )
      ..pages['g'] = {for (var p = 1; p < nextPage; p++) p: _now}
      ..activeGoalId = 'g';
  }

  Future<void> pump(
    WidgetTester tester, {
    List<ReminderCard> reminders = const [reminder945],
    int? lastPage,
    int? savedTranslation,
    String locale = 'fr',
    double textScale = 1,
    Brightness brightness = Brightness.light,
    SeasonalTheme season = SeasonalTheme.none,
  }) async {
    SharedPreferences.setMockInitialValues({
      'mushaf_last_read_page': ?lastPage,
      'selected_quran_translation': ?savedTranslation,
    });
    await locator.reset();
    addTearDown(locator.reset);
    locator
      ..registerSingleton<BookmarkRepository>(_NoBookmarks())
      ..registerSingleton<ReminderRepository>(
        FakeReminderRepository(reminders: reminders),
      )
      ..registerSingleton<QuizRulesRepository>(
        FakeReminderRules(languages: const ['fr', 'en', 'ar']),
      )
      ..registerSingleton<LoadDailyQuestionStatusUseCase>(dailyQuestion)
      ..registerSingleton<CountPrayerSurahsUseCase>(prayer);

    final goalsCubit = ReadingGoalsCubit(
      repository: goals,
      today: () => today,
      now: () => _now,
      totalPages: 604,
    );
    addTearDown(goalsCubit.close);
    await goalsCubit.load();

    final theme = MaterialTheme(season: season);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: goalsCubit),
          BlocProvider(create: (_) => QuranSettingsCubit()..loadSettings()),
          BlocProvider<AudioManagementCubit>(create: (_) => _IdleAudio()),
          BlocProvider(
            create: (_) => SeasonalThemeCubit(
              repository: FakeSeasonalThemeRepository(
                config: FakeSeasonalThemeRepository.ramadanOn,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: brightness == Brightness.dark ? theme.dark() : theme.light(),
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
          onGenerateRoute: (settings) {
            if (settings.name != '/') opened.add(settings);
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => settings.name == '/'
                  ? const HomePage()
                  : Scaffold(body: Text('page ${settings.name}')),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}
