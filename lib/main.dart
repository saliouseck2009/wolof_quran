import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/analytics/analytics.dart';
import 'package:wolof_quran/core/analytics/analytics_navigator_observer.dart';
import 'package:wolof_quran/core/helpers/bloc_observer.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/core/services/listening_service.dart';
import 'package:wolof_quran/core/services/audio_download_queue_service.dart';
import 'package:wolof_quran/core/services/backup_exclusions.dart';
import 'package:wolof_quran/core/services/shared_videos.dart';
import 'package:wolof_quran/domain/repositories/kept_recitations_repository.dart';
import 'package:wolof_quran/domain/repositories/reciter_repository.dart';
import 'package:wolof_quran/domain/repositories/download_repository.dart';
import 'package:wolof_quran/domain/repositories/audio_repository.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_content_repository.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_reminder_usecases.dart';
import 'package:wolof_quran/domain/repositories/free_reading_repository.dart';
import 'package:wolof_quran/domain/repositories/reading_goal_repository.dart';
import 'package:wolof_quran/domain/repositories/seasonal_theme_repository.dart';
import 'package:wolof_quran/domain/usecases/download_surah_audio_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_ayah_audios_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_reciters_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_surah_audio_status_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_cached_audio_availability_usecase.dart';
import 'package:wolof_quran/domain/usecases/mark_audio_updates_seen_usecase.dart';
import 'package:wolof_quran/domain/usecases/refresh_audio_availability_usecase.dart';
import 'package:wolof_quran/presentation/cubits/audio_management_cubit.dart';
import 'package:wolof_quran/presentation/cubits/audio_availability_cubit.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/cubits/free_reading_cubit.dart';
import 'package:wolof_quran/presentation/cubits/reading_goals_cubit.dart';
import 'package:wolof_quran/presentation/reading_goals_app_glue.dart';
import 'package:wolof_quran/presentation/cubits/reciter_cubit.dart';
import 'package:wolof_quran/presentation/cubits/ayah_playback_cubit.dart';
import 'package:wolof_quran/presentation/cubits/audio_download_queue_cubit.dart';
import 'package:wolof_quran/presentation/cubits/surah_mini_player_cubit.dart';
import 'package:wolof_quran/service_locator.dart';

import 'core/navigation/app_routes.dart';
import 'core/navigation/route_observers.dart';
import 'core/config/theme/seasonal_theme.dart';
import 'core/config/theme/theme.dart';
import 'core/config/localization/localization_service.dart';
import 'presentation/analytics/analytics_bloc_observer.dart';
import 'presentation/app_restart.dart';
import 'presentation/cubits/analytics_consent_cubit.dart';
import 'presentation/cubits/language_cubit.dart';
import 'presentation/cubits/seasonal_theme_cubit.dart';
import 'presentation/cubits/theme_cubit.dart';
import 'presentation/views/quiz/quiz_notification_taps.dart';
import 'presentation/widgets/analytics/analytics_consent_prompt.dart';
import 'presentation/widgets/bottom_edge.dart';
import 'presentation/widgets/listening/kept_recitations_prompt.dart';
import 'presentation/widgets/seasonal/seasonal_theme_lifecycle.dart';
import 'presentation/utils/listening.dart';
import 'presentation/widgets/snackbar.dart';
import 'data/datasources/audio_catalog_data_source.dart';
import 'domain/entities/audio_mode.dart';
import 'l10n/generated/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (defaultTargetPlatform == TargetPlatform.android) {
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  }
  await setupDependencies();
  await initializeDateFormatting();
  reportUncaughtErrors();
  Bloc.observer = AnalyticsBlocObserver(
    next: kDebugMode ? SimpleBlocObserver() : null,
  );
  runApp(const AppRestart(child: MyApp()));
  // Media-button launches can have no visible activity or first frame.
  unawaited(initializeBackgroundAudio());
  // The downloaded audio stays out of the iCloud backup.
  unawaited(BackupExclusions.apply(rebuildableDirectories));
  unawaited(getTemporaryDirectory().then(SharedVideos.clear));
  // Daily check of the quiz content, only for people who opened the quiz.
  unawaited(locator<QuizContentRepository>().refreshIfInstalled());
  // The quiz reminders of the next days (does nothing when off).
  unawaited(locator<SyncQuizReminderUseCase>()());
}

/// Kept out of the build: a new observer at each rebuild would lose routes.
final _screenViews = AnalyticsNavigatorObserver();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          lazy: false,
          create: (context) => AnalyticsConsentCubit(
            prefs: locator<SharedPreferences>(),
            service: locator<AnalyticsService>(),
          ),
        ),
        BlocProvider(create: (context) => LanguageCubit()),
        BlocProvider(create: (context) => ThemeCubit()),
        BlocProvider(
          create: (context) => SeasonalThemeCubit(
            repository: locator<SeasonalThemeRepository>(),
          ),
        ),
        BlocProvider(
          create: (context) => ReciterCubit(
            getRecitersUseCase: locator<GetRecitersUseCase>(),
            reciterRepository: locator<ReciterRepository>(),
          )..loadReciters(),
        ),
        BlocProvider(
          create: (context) => AudioManagementCubit(
            downloadSurahAudioUseCase: locator<DownloadSurahAudioUseCase>(),
            getSurahAudioStatusUseCase: locator<GetSurahAudioStatusUseCase>(),
            getAyahAudiosUseCase: locator<GetAyahAudiosUseCase>(),
            audioPlayerService: locator<AudioPlayerService>(),
            downloadRepository: locator<DownloadRepository>(),
            downloadQueue: locator<AudioDownloadQueueService>(),
            wolofBytes: (reciterId, surah) async =>
                (await locator<AudioCatalogDataSource>().load())
                    .byId(wolofArchiveFor(reciterId))
                    ?.surahs[surah]
                    ?.bytes,
          )..initialize(),
        ),
        BlocProvider(
          lazy: false,
          create: (context) => AudioAvailabilityCubit(
            refreshAudioAvailabilityUseCase:
                locator<RefreshAudioAvailabilityUseCase>(),
            getCachedAudioAvailabilityUseCase:
                locator<GetCachedAudioAvailabilityUseCase>(),
            markAudioUpdatesSeenUseCase: locator<MarkAudioUpdatesSeenUseCase>(),
          )..refreshReciter('imamsarr'),
        ),
        BlocProvider(
          lazy: false,
          create: (context) => QuranSettingsCubit(
            reciterRepository: locator<ReciterRepository>(),
          )..loadSettings(),
        ),
        BlocProvider(
          lazy: false,
          create: (context) =>
              ReadingGoalsCubit(repository: locator<ReadingGoalRepository>())
                ..load(),
        ),
        BlocProvider(
          create: (context) =>
              FreeReadingCubit(repository: locator<FreeReadingRepository>()),
        ),
        // provide ayat playback
        BlocProvider(
          create: (context) => AyahPlaybackCubit(
            audioPlayerService: locator<AudioPlayerService>(),
            audioManagementCubit: context.read<AudioManagementCubit>(),
            listening: locator<ListeningService>(),
          ),
        ),
        BlocProvider(
          lazy: false,
          create: (context) => AudioDownloadQueueCubit(
            queueService: locator<AudioDownloadQueueService>(),
          ),
        ),
        BlocProvider(
          lazy: false,
          create: (context) =>
              SurahMiniPlayerCubit(
                  audioPlayerService: locator<AudioPlayerService>(),
                  downloadRepository: locator<DownloadRepository>(),
                  audioRepository: locator<AudioRepository>(),
                  listening: locator<ListeningService>(),
                )
                ..listeningFailures.listen(
                  (block) => CustomSnackbar.showOverPages(
                    AppRoutes.navigatorKey,
                    (localizations) => fetchBlockMessage(localizations, block),
                  ),
                ),
        ),
      ],
      child: Builder(
        builder: (ctx) {
          return MultiBlocListener(
            listeners: [
              ...readingGoalsAppListeners(),
              BlocListener<LanguageCubit, Locale>(
                listener: (_, locale) =>
                    applyLanguageToAudio(locale.languageCode),
              ),
              BlocListener<ReciterCubit, ReciterState>(
                listener: (context, reciterState) {
                  // When reciters are loaded, update the settings cubit
                  if (reciterState is ReciterLoaded) {
                    context.read<QuranSettingsCubit>().loadReciterFromPrefs(
                      reciterState.reciters,
                    );
                    context.read<AudioAvailabilityCubit>().refreshReciters(
                      reciterState.reciters
                          .map((reciter) => reciter.id)
                          .toList(),
                    );
                  }
                },
              ),
              BlocListener<QuranSettingsCubit, QuranSettingsState>(
                // A reciter who has just joined the list changes nothing for
                // the one being heard.
                listenWhen: (previous, current) => current.audioModes.keys.any(
                  (id) => previous.audioModeOf(id) != current.audioModeOf(id),
                ),
                listener: (context, _) =>
                    context.read<SurahMiniPlayerCubit>().reloadAudio(),
              ),
              BlocListener<QuranSettingsCubit, QuranSettingsState>(
                listenWhen: (_, current) => current.withdrawnReciter != null,
                listener: (_, state) => CustomSnackbar.showOverPages(
                  AppRoutes.navigatorKey,
                  (localizations) => localizations.reciterNoLongerAvailable(
                    state.withdrawnReciter!,
                  ),
                ),
              ),
            ],
            child: SeasonalThemeLifecycle(
              child: ReadingGoalsLifecycle(
                child: QuizNotificationTaps(
                  child: AnalyticsConsentPrompt(
                    child: KeptRecitationsPrompt(
                      playing: locator<AudioPlayerService>().currentAudio,
                      repository: locator<KeptRecitationsRepository>(),
                      child: BlocBuilder<LanguageCubit, Locale>(
                        builder: (context, locale) {
                          return BlocBuilder<ThemeCubit, ThemeMode>(
                            builder: (context, themeMode) {
                              // The season only swaps the palette: the user's light
                              // or dark choice still applies.
                              final season = context
                                  .select<SeasonalThemeCubit, SeasonalTheme>(
                                    (cubit) => cubit.state.active,
                                  );
                              final appTheme = MaterialTheme(season: season);
                              return MaterialApp(
                                navigatorKey: AppRoutes.navigatorKey,
                                onGenerateTitle: (context) {
                                  return AppLocalizations.of(
                                        context,
                                      )?.appTitle ??
                                      'Wolof Quran';
                                },
                                debugShowCheckedModeBanner: false,

                                // Localization setup
                                locale: locale,
                                supportedLocales:
                                    LocalizationService.supportedLocales,
                                localizationsDelegates: const [
                                  AppLocalizations.delegate,
                                  GlobalMaterialLocalizations.delegate,
                                  GlobalWidgetsLocalizations.delegate,
                                  GlobalCupertinoLocalizations.delegate,
                                ],

                                // Theme setup
                                theme: appTheme.light(),
                                darkTheme: appTheme.dark(),
                                themeMode: themeMode,
                                builder: (context, child) {
                                  final theme = Theme.of(context);
                                  final isDark =
                                      theme.brightness == Brightness.dark;
                                  final icons = isDark
                                      ? Brightness.light
                                      : Brightness.dark;
                                  return ValueListenableBuilder(
                                    valueListenable: bottomEdgeColor,
                                    builder: (context, edge, page) =>
                                        AnnotatedRegion<SystemUiOverlayStyle>(
                                          value: SystemUiOverlayStyle(
                                            statusBarIconBrightness: icons,
                                            statusBarBrightness:
                                                theme.brightness,
                                            // Only the player colours the
                                            // edge, in a dark green.
                                            systemNavigationBarIconBrightness:
                                                edge == null
                                                ? icons
                                                : Brightness.light,
                                          ),
                                          child: ColoredBox(
                                            color:
                                                edge ??
                                                theme.colorScheme.surface,
                                            child: page,
                                          ),
                                        ),
                                    child: SafeArea(
                                      top: false,
                                      bottom:
                                          defaultTargetPlatform ==
                                          TargetPlatform.android,
                                      left: false,
                                      right: false,
                                      child: child ?? const SizedBox.shrink(),
                                    ),
                                  );
                                },
                                onGenerateRoute: AppRoutes.onGenerateRoutes,
                                navigatorObservers: [
                                  modalRouteObserver,
                                  _screenViews,
                                ],
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
