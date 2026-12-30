import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import 'package:get_it/get_it.dart';
import 'package:quran/quran.dart' as quran;
import 'core/services/reminder_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rxdart/rxdart.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' show databaseFactory;
import 'package:audio_service/audio_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

// Data Sources
import 'data/datasources/reciter_local_data_source.dart';
import 'data/datasources/wolof_only_audio_data_source.dart';
import 'data/datasources/audio_catalog_data_source.dart';
import 'data/datasources/audio_cache_keeper.dart';
import 'data/datasources/audio_local_data_source.dart';
import 'data/datasources/joined_audio_data_source.dart';
import 'data/datasources/database_helper.dart';
import 'data/datasources/downloaded_files_check.dart';
import 'data/datasources/audio_availability_local_data_source.dart';
import 'data/datasources/audio_availability_remote_data_source.dart';
import 'data/datasources/reading_goal_local_data_source.dart';
import 'data/datasources/reading_preferences_data_source.dart';

// Repositories
import 'data/repositories/reciter_repository_impl.dart';
import 'data/repositories/audio_repository_impl.dart';
import 'data/repositories/download_repository_impl.dart';
import 'data/repositories/download_queue_repository_impl.dart';
import 'data/repositories/bookmark_repository_impl.dart';
import 'data/repositories/audio_availability_repository_impl.dart';
import 'data/repositories/corrected_audio_repository_impl.dart';
import 'data/repositories/free_reading_repository_impl.dart';
import 'data/repositories/heard_surahs_repository.dart';
import 'data/repositories/reading_goal_repository_impl.dart';
import 'data/repositories/seasonal_theme_repository_impl.dart';
import 'domain/entities/audio_mode.dart';
import 'domain/repositories/reciter_repository.dart';
import 'domain/repositories/audio_cache_repository.dart';
import 'domain/repositories/audio_repository.dart';
import 'domain/repositories/download_repository.dart';
import 'domain/repositories/download_queue_repository.dart';
import 'domain/repositories/bookmark_repository.dart';
import 'domain/repositories/audio_availability_repository.dart';
import 'domain/repositories/corrected_audio_repository.dart';
import 'domain/repositories/free_reading_repository.dart';
import 'domain/repositories/reading_goal_repository.dart';
import 'domain/repositories/seasonal_theme_repository.dart';

// Use Cases
import 'domain/usecases/get_reciters_usecase.dart';
import 'domain/usecases/download_surah_audio_usecase.dart';
import 'domain/usecases/get_surah_audio_status_usecase.dart';
import 'domain/usecases/get_ayah_audios_usecase.dart';
import 'domain/usecases/download_management_usecases.dart';
import 'domain/usecases/get_downloaded_surahs_usecase.dart';
import 'domain/usecases/refresh_audio_availability_usecase.dart';
import 'domain/usecases/get_cached_audio_availability_usecase.dart';
import 'domain/usecases/mark_audio_updates_seen_usecase.dart';

// Services
import 'core/analytics/analytics.dart';
import 'core/analytics/audio_analytics.dart';
import 'core/analytics/download_analytics.dart';
import 'core/services/audio_player_service.dart';
import 'core/services/audio_separate_switch.dart';
import 'core/services/audio_coordinator.dart';
import 'core/services/tafsir_verse_player.dart';
import 'data/datasources/quiz/quiz_listening_local_data_source.dart';
import 'domain/entities/quiz/listening_passage.dart';
import 'domain/entities/quiz/quiz_features.dart';
import 'domain/repositories/quiz/listening_passage_repository.dart';
import 'domain/usecases/quiz/after_listening_usecases.dart';
import 'presentation/utils/download_network_guard.dart';
import 'presentation/views/quiz/after_listening_services.dart';
import 'core/services/quiz_clip_player.dart';
import 'core/services/quiz_recitation_player.dart';
import 'core/services/audio_download_queue_service.dart';
import 'core/services/quran_audio_handler.dart';
import 'core/services/reading_reminder_service.dart';
import 'data/datasources/quiz/quiz_recitations.dart';
import 'data/datasources/recitation_keeper.dart';
import 'data/datasources/recitation_service_data_source.dart';
import 'data/datasources/remote_config_service.dart';

// Quiz
import 'core/config/localization/localization_service.dart';
import 'core/quiz/quiz_clock.dart';
import 'core/mushaf/mushaf_fonts.dart';
import 'core/services/app_info_service.dart';
import 'core/services/app_notifications.dart';
import 'core/services/audio_notification_channel.dart';
import 'core/quiz/quiz_config.dart';
import 'core/quiz/quiz_sounds.dart';
import 'data/datasources/quiz/quiz_content_installer.dart';
import 'data/datasources/quiz/quiz_progress_local_data_source.dart';
import 'data/datasources/quiz/quiz_content_source.dart';
import 'data/datasources/quiz/quiz_content_store.dart';
import 'data/datasources/quiz/quiz_audio_cache.dart';
import 'data/datasources/quiz/quiz_audio_download_client.dart';
import 'data/datasources/quiz/quiz_audio_download_queue.dart';
import 'data/datasources/quiz/quiz_audio_verse_source.dart';
import 'data/datasources/quiz/quiz_devine_local_data_source.dart';
import 'data/repositories/quiz/quiz_content_repository_impl.dart';
import 'data/datasources/quiz/notification_quiz_reminder_sink.dart';
import 'data/repositories/quiz/quiz_progress_repository_impl.dart';
import 'data/repositories/quiz/quiz_settings_repository_impl.dart';
import 'data/repositories/quiz/quiz_rules_repository_impl.dart';
import 'data/repositories/quiz/quiz_texts_repository_impl.dart';
import 'data/repositories/quiz/recits_repository_impl.dart';
import 'data/repositories/quiz/devine_repository_impl.dart';
import 'data/repositories/quiz/epreuve_repository_impl.dart';
import 'data/repositories/quiz/memorisation_repository_impl.dart';
import 'data/repositories/quiz/duel_repository_impl.dart';
import 'data/repositories/quiz/badge_repository_impl.dart';
import 'data/repositories/quiz/performance_repository_impl.dart';
import 'data/repositories/quiz/quiz_audio_storage_repository_impl.dart';
import 'data/datasources/daily_activity_local_data_source.dart';
import 'data/repositories/practice_activity_repository_impl.dart';
import 'domain/repositories/practice_activity_repository.dart';
import 'domain/usecases/practice_activity_usecases.dart';
import 'domain/repositories/quiz/quiz_content_repository.dart';
import 'domain/repositories/quiz/quiz_progress_repository.dart';
import 'domain/repositories/quiz/quiz_rules_repository.dart';
import 'domain/repositories/quiz/quiz_settings_repository.dart';
import 'domain/repositories/quiz/quiz_texts_repository.dart';
import 'domain/repositories/reminder_repository.dart';
import 'data/repositories/reminder_repository_impl.dart';
import 'domain/repositories/quiz/recits_repository.dart';
import 'domain/repositories/quiz/devine_repository.dart';
import 'domain/repositories/quiz/quiz_audio_storage_repository.dart';
import 'domain/repositories/quiz/epreuve_repository.dart';
import 'domain/repositories/quiz/memorisation_repository.dart';
import 'domain/usecases/quiz/challenge_usecases.dart';
import 'domain/usecases/quiz/duel_usecases.dart';
import 'domain/usecases/quiz/badge_usecases.dart';
import 'domain/usecases/quiz/performance_usecases.dart';
import 'domain/usecases/quiz/memorisation_usecases.dart';
import 'domain/usecases/quiz/prepare_quiz_content_usecase.dart';
import 'domain/usecases/quiz/daily_question_usecases.dart';
import 'domain/usecases/quiz/medal_usecases.dart';
import 'domain/usecases/quiz/quiz_game_usecases.dart';
import 'domain/usecases/quiz/quiz_home_usecase.dart';
import 'domain/usecases/quiz/quiz_language_usecase.dart';
import 'domain/usecases/quiz/quiz_reminder_usecases.dart';
import 'domain/usecases/quiz/collection_usecases.dart';
import 'domain/usecases/quiz/mastery_usecases.dart';
import 'domain/usecases/quiz/numbers_usecases.dart';
import 'domain/usecases/quiz/prayer_goal_usecases.dart';
import 'domain/repositories/quiz/mastery_repository.dart';
import 'data/repositories/quiz/mastery_repository_impl.dart';
import 'domain/repositories/quiz/surah_facts_repository.dart';
import 'data/repositories/quiz/surah_facts_repository_impl.dart';
import 'data/repositories/quiz/surah_sound_repository_impl.dart';
import 'domain/usecases/quiz/reset_quiz_usecase.dart';
import 'core/services/backup_files.dart';
import 'data/repositories/progress_backup_repository_impl.dart';
import 'core/services/audio_network.dart';
import 'core/services/listening_service.dart';
import 'data/datasources/verse_archive_data_source.dart';
import 'data/datasources/verse_fetcher.dart';
import 'data/repositories/listening_repository_impl.dart';
import 'domain/repositories/kept_recitations_repository.dart';
import 'domain/repositories/listening_repository.dart';
import 'presentation/widgets/backup/progress_backup_sheet.dart';
import 'domain/usecases/quiz/recit_overview_usecase.dart';
import 'domain/usecases/quiz/start_devine_usecase.dart';
import 'presentation/views/quiz/quiz_services.dart';

final locator = GetIt.instance;

/// Whether the app fetches by itself what is listened to. The remote config is
/// registered after what reads it.
bool isAutoDownloadOn() =>
    locator.isRegistered<RemoteConfigService>() &&
    locator<RemoteConfigService>().autoDownload;

/// Whether the voices besides Imam Sarr are offered, see [AudioSeparateSwitch].
bool areSeparateVoicesOffered() =>
    locator.isRegistered<AudioSeparateSwitch>() &&
    locator<AudioSeparateSwitch>().isOpen;

Future<void> setupDependencies() async {
  // External dependencies
  locator.registerLazySingleton<Dio>(() => Dio());

  // Services
  locator.registerSingleton<AnalyticsService>(createAnalyticsService());
  final audioPlayerService = AudioPlayerService();
  AudioAnalytics.follow(audioPlayerService);
  locator.registerSingleton<AudioPlayerService>(audioPlayerService);
  final quizRecitationPlayer = QuizRecitationPlayer();
  locator.registerSingleton<QuizRecitationPlayer>(quizRecitationPlayer);
  locator.registerSingleton<AudioCoordinator>(
    AudioCoordinator(
      tafsir: AudioPlayerTafsirPort(audioPlayerService),
      quiz: quizRecitationPlayer,
    ),
  );

  // Data Sources
  locator.registerLazySingleton<AudioCatalogDataSource>(
    () => AudioCatalogDataSource(
      // The preferences are registered later.
      isRemoved: (archiveId) =>
          locator.isRegistered<RecitationServiceDataSource>() &&
          locator<RecitationServiceDataSource>().isRemoved(archiveId),
      removals: Rx.defer(
        () => locator<RecitationServiceDataSource>().removals,
        reusable: true,
      ),
    ),
  );
  locator.registerLazySingleton<ReciterLocalDataSource>(
    () => ReciterLocalDataSource(
      catalog: locator<AudioCatalogDataSource>(),
      // The remote config is registered later.
      defaultReciter: () => locator.isRegistered<RemoteConfigService>()
          ? locator<RemoteConfigService>().defaultReciter
          : null,
      defaultReciterChanges: Rx.defer(
        () => locator<RemoteConfigService>().defaultReciterChanges,
        reusable: true,
      ),
      hasFiles: (reciterId) async =>
          (await locator<DownloadRepositoryImpl>().getDownloadedSurahs(
            reciterId,
          )).isNotEmpty,
      isOpen: areSeparateVoicesOffered,
      openChanges: Rx.defer(
        () => locator<AudioSeparateSwitch>().changes,
        reusable: true,
      ),
    ),
  );
  locator.registerLazySingleton<AudioLocalDataSource>(() {
    final source = AudioLocalDataSource(
      locator<Dio>(),
      catalog: locator<AudioCatalogDataSource>(),
      isInUse: audioPlayerService.holdsSurah,
      isWholeRequired: isAutoDownloadOn,
      areVoicesClosed: () => !areSeparateVoicesOffered(),
      isWolofOffered: () => locator<ReciterLocalDataSource>().isSeparate(),
      fetchMissing: (archiveId, surah, {onProgress}) async {
        if (!isAutoDownloadOn() && !isFoundationVoice(archiveId)) return false;
        await locator<VerseFetcher>().fetchAll(
          archiveId,
          surah,
          onProgress: onProgress,
        );
        return true;
      },
      onReplacing: (archiveId, surah) =>
          locator<VerseFetcher>().forget(archiveId, surah),
      recitationState: (archiveId) =>
          locator<RecitationServiceDataSource>().stateOf(archiveId),
    );
    // Corrected files wait for the player to leave their surah. The delay
    // keeps them away from a surah that is being started again.
    audioPlayerService.currentAudio
        .debounceTime(const Duration(seconds: 2))
        .listen((_) => source.applyReadyReplacements());
    return source;
  });
  locator.registerLazySingleton<AudioNetwork>(() => DeviceAudioNetwork());
  locator.registerLazySingleton<VerseFetcher>(() {
    final files = locator<AudioLocalDataSource>();
    return VerseFetcher(
      archives: VerseArchiveDataSource(
        Dio(BaseOptions(connectTimeout: const Duration(seconds: 15))),
      ),
      store: files.files,
      network: locator<AudioNetwork>(),
      addressOf: files.addressOf,
      isClosed: files.isClosed,
      keepersOf: (archiveId, surah) async =>
          await files.isSurahAudioDownloaded(archiveId, surah)
          ? files.keepersOf(archiveId, surah)
          : const {},
      isMobileDataAllowed: () =>
          locator<SharedPreferences>().getBool(
            ListeningRepositoryImpl.mobileDataKey,
          ) ??
          false,
    );
  });
  locator.registerLazySingleton<WolofOnlyAudioDataSource>(
    () => WolofOnlyAudioDataSource(),
  );
  locator.registerLazySingleton<JoinedAudioDataSource>(
    () => JoinedAudioDataSource(isInUse: audioPlayerService.holdsSurah),
  );
  locator.registerLazySingleton<DatabaseHelper>(() => DatabaseHelper());
  locator.registerLazySingleton<AudioAvailabilityLocalDataSource>(
    () => AudioAvailabilityLocalDataSource(),
  );
  locator.registerLazySingleton<AudioAvailabilityRemoteDataSource>(
    () => AudioAvailabilityRemoteDataSource(
      locator<Dio>(),
      catalog: locator<AudioCatalogDataSource>(),
    ),
  );
  locator.registerLazySingleton<ReadingGoalLocalDataSource>(
    () => ReadingGoalLocalDataSource(locator<DatabaseHelper>()),
  );
  locator.registerLazySingleton<ReadingPreferencesDataSource>(
    () => ReadingPreferencesDataSource(),
  );

  // Repositories
  locator.registerLazySingleton<ReciterRepository>(
    () => ReciterRepositoryImpl(locator<ReciterLocalDataSource>()),
  );
  locator.registerLazySingleton<AudioRepositoryImpl>(
    () => AudioRepositoryImpl(
      locator<AudioLocalDataSource>(),
      reciters: locator<ReciterLocalDataSource>(),
      wolofOnlyDataSource: locator<WolofOnlyAudioDataSource>(),
      joinedDataSource: locator<JoinedAudioDataSource>(),
      receivedVersion: locator<AudioLocalDataSource>().receivedVersion,
      wolofGain: (reciterId, surah) async {
        final catalog = await locator<AudioCatalogDataSource>().load();
        return catalog.byId(reciterId)?.wolofGains[surah] ?? 0;
      },
      wolofReleaser: locator<AudioLocalDataSource>().releaseWolof,
      beforePlaying: (reciterId, surah) =>
          locator<RecitationKeeper>().beforePlaying(reciterId, surah),
    ),
  );
  locator.registerLazySingleton<AudioRepository>(
    () => locator<AudioRepositoryImpl>(),
  );
  locator.registerLazySingleton<ListeningRepository>(
    () => ListeningRepositoryImpl(
      fetcher: locator<VerseFetcher>(),
      store: locator<AudioLocalDataSource>().files,
      files: locator<AudioLocalDataSource>(),
      audio: locator<AudioRepositoryImpl>(),
      prefs: locator<SharedPreferences>(),
      isOn: isAutoDownloadOn,
      cache: locator<AudioCacheKeeper>(),
    ),
  );
  locator.registerLazySingleton<ListeningService>(
    () => ListeningService(
      player: locator<AudioPlayerService>(),
      repository: locator<ListeningRepository>(),
      audio: locator<AudioRepository>(),
    ),
  );
  // One record per archive, for the queue; the screens go through
  // [DownloadRepository], which counts the Wolof of a reciter with him.
  locator.registerLazySingleton<DownloadRepositoryImpl>(
    () => DownloadRepositoryImpl(
      locator<DatabaseHelper>(),
      beforeFirstRead: () async {
        final files = locator<AudioLocalDataSource>();
        // First: the check forgets a surah whose folder is not in place.
        await files.finishInterruptedReplacements();
        await DownloadedFilesCheck(
          () => locator<DatabaseHelper>().database,
          files.getSurahAudioPath,
        ).run();
      },
    ),
  );
  locator.registerLazySingleton<DownloadRepository>(
    () => HeardSurahsRepository(
      locator<DownloadRepositoryImpl>(),
      locator<ReciterLocalDataSource>().modeOf,
      isWolofKeptAlone: locator<AudioLocalDataSource>().isWolofKeptAlone,
    ),
  );
  Future<List<String>> archivesOf(String reciterId) async => archivesFor(
    reciterId,
    await locator<ReciterLocalDataSource>().modeOf(reciterId),
  );
  locator.registerLazySingleton<CorrectedAudioRepository>(
    () => CorrectedAudioRepositoryImpl(
      locator<DownloadRepositoryImpl>(),
      locator<AudioLocalDataSource>(),
      catalog: locator<AudioCatalogDataSource>(),
      archivesOf: archivesOf,
      isClosed: locator<AudioLocalDataSource>().isClosed,
    ),
  );
  locator.registerLazySingleton<DownloadQueueRepository>(
    () => DownloadQueueRepositoryImpl(locator<DatabaseHelper>()),
  );
  locator.registerLazySingleton<BookmarkRepository>(
    () => BookmarkRepositoryImpl(locator<DatabaseHelper>()),
  );
  locator.registerLazySingleton<AudioAvailabilityRepository>(
    () => AudioAvailabilityRepositoryImpl(
      remoteDataSource: locator<AudioAvailabilityRemoteDataSource>(),
      localDataSource: locator<AudioAvailabilityLocalDataSource>(),
    ),
  );
  locator.registerLazySingleton<ReadingGoalRepository>(
    () => ReadingGoalRepositoryImpl(
      localDataSource: locator<ReadingGoalLocalDataSource>(),
      preferences: locator<ReadingPreferencesDataSource>(),
    ),
  );
  locator.registerLazySingleton<FreeReadingRepository>(
    () => FreeReadingRepositoryImpl(() => locator<DatabaseHelper>().database),
  );

  // Use Cases
  locator.registerLazySingleton<GetRecitersUseCase>(
    () => GetRecitersUseCase(locator<ReciterRepository>()),
  );
  locator.registerLazySingleton<DownloadSurahAudioUseCase>(
    () => DownloadSurahAudioUseCase(locator<AudioRepository>()),
  );
  locator.registerLazySingleton<GetSurahAudioStatusUseCase>(
    () => GetSurahAudioStatusUseCase(locator<AudioRepository>()),
  );
  locator.registerLazySingleton<GetAyahAudiosUseCase>(
    () => GetAyahAudiosUseCase(locator<AudioRepository>()),
  );
  locator.registerLazySingleton<CheckSurahDownloadStatusUseCase>(
    () => CheckSurahDownloadStatusUseCase(locator<DownloadRepository>()),
  );
  locator.registerLazySingleton<MarkSurahDownloadedUseCase>(
    () => MarkSurahDownloadedUseCase(locator<DownloadRepository>()),
  );
  locator.registerLazySingleton<RemoveSurahDownloadUseCase>(
    () => RemoveSurahDownloadUseCase(locator<DownloadRepository>()),
  );
  locator.registerLazySingleton<GetDownloadedSurahsUseCase>(
    () => GetDownloadedSurahsUseCase(locator<DownloadRepository>()),
  );
  locator.registerLazySingleton<RefreshAudioAvailabilityUseCase>(
    () =>
        RefreshAudioAvailabilityUseCase(locator<AudioAvailabilityRepository>()),
  );
  locator.registerLazySingleton<GetCachedAudioAvailabilityUseCase>(
    () => GetCachedAudioAvailabilityUseCase(
      locator<AudioAvailabilityRepository>(),
    ),
  );
  locator.registerLazySingleton<MarkAudioUpdatesSeenUseCase>(
    () => MarkAudioUpdatesSeenUseCase(locator<AudioAvailabilityRepository>()),
  );

  locator.registerLazySingleton<AudioDownloadQueueService>(
    () => AudioDownloadQueueService(
      queueRepository: locator<DownloadQueueRepository>(),
      audioRepository: locator<AudioRepository>(),
      downloadRepository: locator<DownloadRepositoryImpl>(),
      hasWifi: DownloadNetworkGuard.canAutoDownload,
      archivesOf: (reciterId) async =>
          (await locator<AudioCatalogDataSource>().load()).archivesToDownload(
            reciterId,
            await locator<ReciterLocalDataSource>().modeOf(reciterId),
          ),
      onWolofAlone: locator<AudioLocalDataSource>().keepWolofAlone,
    ),
  );
  DownloadAnalytics.follow(locator<AudioDownloadQueueService>());

  // The only owner of the notifications plugin, shared by the reading
  // reminders and the quiz.
  locator.registerLazySingleton<AppNotifications>(() => AppNotifications());

  locator.registerLazySingleton<ReadingReminderService>(
    () => ReadingReminderService(
      scheduler: LocalNotificationsReminderScheduler(
        locator<AppNotifications>(),
      ),
    ),
  );

  // Remote Config
  final prefs = await SharedPreferences.getInstance();
  locator.registerSingleton<SharedPreferences>(prefs);
  final audioCache = AudioCacheKeeper(
    audio: locator<AudioLocalDataSource>(),
    joined: locator<JoinedAudioDataSource>(),
    wolofOnly: locator<WolofOnlyAudioDataSource>(),
    prefs: prefs,
    isHeld: audioPlayerService.holdsSurah,
    isComing: (archiveId, surah) =>
        locator<VerseFetcher>().isComing(archiveId, surah),
    comingBytes: () => locator<VerseFetcher>().comingBytes,
    stopComing: (isNeeded) => locator<VerseFetcher>().stopUnless(isNeeded),
  );
  audioCache.follow(
    verses: audioPlayerService.verseCompleted,
    isStopped: audioPlayerService.currentAudio.map((audio) => audio == null),
  );
  locator
    ..registerSingleton<AudioCacheKeeper>(audioCache)
    ..registerSingleton<AudioCacheRepository>(audioCache);
  locator.registerSingleton<RecitationServiceDataSource>(
    RecitationServiceDataSource(
      dio: Dio(),
      prefs: prefs,
      remoteUrl: () => locator<RemoteConfigService>().recitationServiceUrl,
    ),
  );
  final recitationKeeper = RecitationKeeper(
    audio: locator<AudioLocalDataSource>(),
    joined: locator<JoinedAudioDataSource>(),
    catalog: locator<AudioCatalogDataSource>(),
    service: locator<RecitationServiceDataSource>(),
    prefs: prefs,
    isInUse: (reciterId, surah) =>
        audioCache.isInUse(reciterId, surah) ||
        locator<VerseFetcher>().isComing(reciterId, surah),
    removeDownload: (archiveId, surah) =>
        locator<DownloadRepositoryImpl>().removeSurahDownload(archiveId, surah),
    fetchAgain: (archiveId, surah) async {
      final fetcher = locator<VerseFetcher>();
      fetcher.start(await fetcher.open(surah: surah, archives: [archiveId]));
    },
    selectedReciter: () =>
        locator<ReciterLocalDataSource>().getSelectedReciterId(),
  );
  locator
    ..registerSingleton<RecitationKeeper>(recitationKeeper)
    ..registerSingleton<KeptRecitationsRepository>(recitationKeeper);
  audioPlayerService.currentAudio
      .debounceTime(const Duration(seconds: 2))
      .listen((_) => recitationKeeper.sweepLeft());
  final remoteConfigService = RemoteConfigService(
    dio: locator<Dio>(),
    prefs: prefs,
  );
  // Non-blocking init — fetches config in background.
  remoteConfigService.init();
  locator.registerSingleton<RemoteConfigService>(remoteConfigService);
  locator.registerSingleton<AudioSeparateSwitch>(
    AudioSeparateSwitch(
      received: () => remoteConfigService.separateAudio,
      receptions: remoteConfigService.separateAudioChanges,
      isHeard: () => audioPlayerService.currentPlayingAudio != null,
      stops: audioPlayerService.currentAudio.where((audio) => audio == null),
    ),
  );
  locator.registerLazySingleton<SeasonalThemeRepository>(
    () => SeasonalThemeRepositoryImpl(
      remoteConfig: remoteConfigService,
      prefs: prefs,
    ),
  );

  // Nothing waits for it, and nothing old is played before it is done.
  locator<AudioCatalogDataSource>().changes.listen(
    (_) => recitationKeeper.sweep(),
  );
  AppLifecycleListener(onResume: recitationKeeper.check);
  unawaited(recitationKeeper.check());

  _registerQuiz(prefs);
}

const _quizContentFolder = 'quiz_content';
const _quizAudioFolder = 'quiz_audio';

/// What the app can download or build again: out of the backup of the phone.
Future<List<Directory>> rebuildableDirectories() async {
  final documents = await getApplicationDocumentsDirectory();
  final support = await getApplicationSupportDirectory();
  return [
    Directory(p.join(documents.path, AudioLocalDataSource.folderName)),
    Directory(p.join(documents.path, MushafFonts.folderName)),
    Directory(p.join(support.path, _quizContentFolder)),
    Directory(p.join(support.path, _quizAudioFolder)),
  ];
}

void _registerQuiz(SharedPreferences prefs) {
  locator.registerLazySingleton<QuizClock>(() => QuizClock());
  locator.registerLazySingleton<QuizContentStore>(
    () => QuizContentStore(() async {
      final support = await getApplicationSupportDirectory();
      return Directory(p.join(support.path, _quizContentFolder));
    }),
  );
  locator.registerLazySingleton<QuizContentRepository>(
    () => QuizContentRepositoryImpl(
      installer: QuizContentInstaller(
        source: HttpQuizContentSource(
          // Own client: the shared one has no connect timeout, and a stalled
          // network would leave the quiz waiting.
          dio: Dio(BaseOptions(connectTimeout: const Duration(seconds: 10))),
          baseUrl: quizContentBaseUrl,
        ),
        store: locator<QuizContentStore>(),
        packIds: QuizFeatures.requiredPackIds(),
        now: locator<QuizClock>().nowUtc,
        appVersion: AppInfoService.getAppVersionLabel,
      ),
      store: locator<QuizContentStore>(),
      today: locator<QuizClock>().today,
    ),
  );
  locator.registerLazySingleton<ReminderRepository>(
    () => ReminderRepositoryImpl(
      databaseHelper: locator<DatabaseHelper>(),
      contentStore: locator<QuizContentStore>(),
      installedVersion: () async =>
          (await locator<QuizContentRepository>().installed())?.contentVersion,
      englishVerses: (surah, start, end) => [
        for (var ayah = start; ayah <= end; ayah++)
          quran.getVerseTranslation(
            surah,
            ayah,
            translation: quran.Translation.enSaheeh,
          ),
      ].join(' '),
    ),
  );
  locator.registerLazySingleton<QuizRulesRepository>(
    () => QuizRulesRepositoryImpl(locator<QuizContentStore>()),
  );
  locator.registerLazySingleton<QuizLanguageUseCase>(
    () => QuizLanguageUseCase(
      () async => (await LocalizationService.getCurrentLocale()).languageCode,
      locator<QuizRulesRepository>(),
    ),
  );
  locator.registerLazySingleton<QuizTextsRepository>(
    () => QuizTextsRepositoryImpl(
      locator<QuizContentStore>(),
      language: locator<QuizLanguageUseCase>().call,
    ),
  );
  locator.registerLazySingleton<RecitsRepository>(
    () => RecitsRepositoryImpl(
      locator<QuizContentStore>(),
      language: locator<QuizLanguageUseCase>().call,
    ),
  );
  locator.registerLazySingleton<DevineRepository>(
    () => DevineRepositoryImpl(
      locator<QuizContentStore>(),
      language: locator<QuizLanguageUseCase>().call,
    ),
  );
  locator.registerLazySingleton<MasteryRepository>(
    () => MasteryRepositoryImpl(
      () => locator<DatabaseHelper>().database,
      locator<QuizClock>(),
    ),
  );
  locator.registerLazySingleton<SurahFactsRepository>(
    () => SurahFactsRepositoryImpl(
      locator<QuizContentStore>(),
      language: locator<QuizLanguageUseCase>().call,
    ),
  );
  locator.registerLazySingleton<MemorisationRepository>(
    () => MemorisationRepositoryImpl(locator<QuizContentStore>()),
  );
  locator.registerLazySingleton<EpreuveRepository>(
    () => EpreuveRepositoryImpl(
      locator<QuizContentStore>(),
      language: locator<QuizLanguageUseCase>().call,
    ),
  );
  locator.registerLazySingletonAsync<QuizDevineLocalDataSource>(
    () async =>
        QuizDevineLocalDataSource(await locator<DatabaseHelper>().database),
  );
  locator.registerLazySingleton<StartDevineUseCase>(
    () => StartDevineUseCase(
      devine: locator<DevineRepository>(),
      rules: locator<QuizRulesRepository>(),
      texts: locator<QuizTextsRepository>(),
      progress: locator<QuizProgressRepository>(),
      clock: locator<QuizClock>(),
    ),
  );
  locator.registerLazySingleton<PrepareQuizContentUseCase>(
    () => PrepareQuizContentUseCase(locator<QuizContentRepository>()),
  );
  locator.registerLazySingleton<QuizProgressRepository>(
    () => QuizProgressRepositoryImpl(
      QuizProgressLocalDataSource(() => locator<DatabaseHelper>().database),
      locator<QuizClock>(),
    ),
  );
  // Days of practice: Mushaf pages read (with or without a goal) and quiz
  // answers, shared by the reader and the quiz.
  locator.registerLazySingleton<PracticeActivityRepository>(
    () => PracticeActivityRepositoryImpl(
      DailyActivityLocalDataSource(() => locator<DatabaseHelper>().database),
    ),
  );
  locator.registerLazySingleton<RecordReadingPageUseCase>(
    () => RecordReadingPageUseCase(
      locator<PracticeActivityRepository>(),
      locator<QuizClock>(),
    ),
  );
  locator.registerLazySingleton<LoadPracticeSummaryUseCase>(
    () => LoadPracticeSummaryUseCase(
      locator<PracticeActivityRepository>(),
      locator<QuizRulesRepository>(),
      locator<QuizClock>(),
    ),
  );
  locator.registerLazySingleton<LoadDailyQuestionStatusUseCase>(
    () => LoadDailyQuestionStatusUseCase(
      locator<QuizRulesRepository>(),
      locator<QuizProgressRepository>(),
      locator<QuizClock>(),
    ),
  );
  locator.registerLazySingleton<CountPrayerSurahsUseCase>(
    () => CountPrayerSurahsUseCase(
      locator<MasteryRepository>(),
      locator<QuizRulesRepository>(),
    ),
  );
  locator.registerLazySingleton<QuizSettingsRepository>(
    () => QuizSettingsRepositoryImpl(prefs),
  );
  locator.registerLazySingleton<SyncQuizReminderUseCase>(
    () => SyncQuizReminderUseCase(
      settings: locator<QuizSettingsRepository>(),
      content: locator<QuizContentRepository>(),
      recits: locator<RecitsRepository>(),
      rules: locator<QuizRulesRepository>(),
      texts: locator<QuizTextsRepository>(),
      progress: locator<QuizProgressRepository>(),
      clock: locator<QuizClock>(),
      sink: NotificationQuizReminderSink(locator<AppNotifications>()),
    ),
  );
  locator.registerLazySingleton<ProgressBackupServices>(
    () => ProgressBackupServices(
      repository: ProgressBackupRepositoryImpl(
        database: () => locator<DatabaseHelper>().database,
        settings: prefs,
        temporary: getTemporaryDirectory,
        factory: databaseFactory,
        now: DateTime.now,
      ),
      files: const DeviceBackupFiles(),
      beforeRestore: () => locator<AudioPlayerService>().stop(),
      afterRestore: () => _resumeReminders(prefs),
    ),
  );
  locator.registerLazySingleton<QuizServices>(() {
    final clock = locator<QuizClock>();
    final progress = locator<QuizProgressRepository>();
    final recits = locator<RecitsRepository>();
    final rules = locator<QuizRulesRepository>();
    final mastery = _masteryServices();
    final collection = LoadCollectionUseCase(
      locator<SurahFactsRepository>(),
      progress,
      locator<MasteryRepository>(),
      rules,
      clock,
    );
    final memorisation = LoadMemorisationUseCase(
      locator<MemorisationRepository>(),
      locator<SurahFactsRepository>(),
      progress,
    );
    final loadChallenge = LoadChallengeUseCase(
      locator<SurahFactsRepository>(),
      progress,
      rules,
    );
    final startChallenge = StartChallengeUseCase(
      recits,
      locator<SurahFactsRepository>(),
      rules,
      progress,
      clock,
    );
    final performance = PerformanceRepositoryImpl(
      () => locator<DatabaseHelper>().database,
    );
    return QuizServices(
      textsRepository: locator<QuizTextsRepository>(),
      recits: recits,
      rules: rules,
      progress: progress,
      clock: clock,
      startManche: StartMancheUseCase(recits, rules, progress, clock),
      startRevision: StartRevisionUseCase(
        recits,
        rules,
        progress,
        clock,
        devine: locator<DevineRepository>(),
        epreuve: locator<EpreuveRepository>(),
        texts: locator<QuizTextsRepository>(),
        surahFacts: locator<SurahFactsRepository>(),
        memorisation: locator<MemorisationRepository>(),
      ),
      collection: collection,
      memorisation: MemorisationServices(
        load: memorisation,
        start: StartMemorisationUseCase(
          locator<MemorisationRepository>(),
          locator<SurahFactsRepository>(),
          locator<QuizTextsRepository>(),
          rules,
          progress,
          clock,
        ),
        audio: () => locator.isRegistered<ReminderAudio>()
            ? locator<ReminderAudio>()
            : null,
        storage: installedQuizAudioStorage,
      ),
      challenge: ChallengeServices(
        load: loadChallenge,
        start: startChallenge,
        record: RecordChallengeAnswerUseCase(progress, clock, startChallenge),
        finish: FinishChallengeUseCase(progress),
      ),
      duel: DuelServices(
        draw: DrawDuelUseCase(
          recits,
          locator<SurahFactsRepository>(),
          locator<DevineRepository>(),
          locator<QuizTextsRepository>(),
        ),
        save: SaveDuelUseCase(
          DuelRepositoryImpl(() => locator<DatabaseHelper>().database),
          clock,
        ),
        keepAwake: _keepAwake,
      ),
      performance: PerformanceServices(
        load: LoadPerformanceUseCase(
          performance: performance,
          practice: locator<LoadPracticeSummaryUseCase>(),
          recits: recits,
          progress: progress,
          collection: collection,
          rules: rules,
          clock: clock,
        ),
        calendar: LoadPracticeCalendarUseCase(
          locator<PracticeActivityRepository>(),
          rules,
          clock,
        ),
        questionsPerDay: LoadQuestionsPerDayUseCase(performance, clock),
        reading: LoadReadingFiguresUseCase(
          locator<ReadingGoalRepository>(),
          locator<FreeReadingRepository>(),
          clock,
        ),
        badges: CheckBadgesUseCase(
          badges: BadgeRepositoryImpl(() => locator<DatabaseHelper>().database),
          performance: performance,
          activity: locator<PracticeActivityRepository>(),
          practice: locator<LoadPracticeSummaryUseCase>(),
          progress: progress,
          collection: collection,
          rules: rules,
          clock: clock,
        ),
      ),
      sounds: const QuizSounds(isReciting: _isReciting),
      mastery: mastery,
      numbers: _numbersServices(),
      startCollection: StartCollectionUseCase(
        locator<SurahFactsRepository>(),
        collection,
        rules,
        progress,
        clock,
      ),
      startQuickRound: StartQuickRoundUseCase(recits, rules, progress, clock),
      startDailyQuestion: StartDailyQuestionUseCase(
        recits,
        rules,
        progress,
        clock,
      ),
      practiceSummary: locator<LoadPracticeSummaryUseCase>(),
      countDueReviews: CountDueReviewsUseCase(recits, progress, clock),
      quizHome: LoadQuizHomeUseCase(
        recits,
        rules,
        progress,
        clock,
        locator<LoadPracticeSummaryUseCase>(),
        collection: collection,
        memorisation: memorisation,
        challenge: loadChallenge,
        mastery: mastery.load,
        prayer: mastery.prayer,
      ),
      settings: locator<QuizSettingsRepository>(),
      syncReminder: locator<SyncQuizReminderUseCase>(),
      medals: LoadMedalsUseCase(
        recits,
        progress,
        locator<QuizSettingsRepository>(),
      ),
      resetQuiz: ResetQuizUseCase(
        progress,
        locator<QuizSettingsRepository>(),
        locator<SyncQuizReminderUseCase>(),
      ),
      recordAnswer: RecordAnswerUseCase(progress, clock),
      saveHelp: SaveHelpUseCase(progress),
      recitOverview: LoadRecitOverviewUseCase(recits, progress),
    );
  });
  _registerAfterListening();
}

/// « Après l'écoute »: follows the verses the tafsir plays to their end.
void _registerAfterListening() {
  final passages = QuizListeningLocalDataSource.lazy(
    () => locator<DatabaseHelper>().database,
  );
  locator.registerSingleton<ListeningPassageRepository>(passages);
  final tracker = AfterListeningTracker(
    passages: passages,
    epreuve: locator<EpreuveRepository>(),
    rules: locator<QuizRulesRepository>(),
    clock: locator<QuizClock>(),
    isEnabled: () async {
      final switchedOn =
          kDebugMode ||
          quizPrototypeEnabled ||
          locator<RemoteConfigService>().quizEnabled;
      if (!switchedOn) return false;
      final rules = await locator<QuizRulesRepository>().rules();
      return QuizFeatures(rules).isAvailable(QuizFeature.afterListening);
    },
  );
  final audio = locator<AudioPlayerService>();
  final verses = TafsirVersePlayer(
    // Always the voice of Imam Sarr: this player explains a verse in Wolof,
    // whoever recites the Quran in the app.
    findFile: (surah, ayah, _) async {
      for (final id in [imamSarrId, ...wolofArchiveIds]) {
        final ayahs = isAutoDownloadOn()
            ? await locator<ListeningRepository>().versesThere(
                id,
                surah,
                ayahs: {ayah},
              )
            : await locator<AudioRepository>().getAyahAudios(id, surah);
        for (final audio in ayahs) {
          if (audio.ayahNumber == ayah && File(audio.localPath).existsSync()) {
            return (path: audio.localPath, duration: audio.duration);
          }
        }
      }
      return null;
    },
    coordinator: locator<AudioCoordinator>(),
    player: locator<QuizRecitationPlayer>(),
  );
  locator.registerSingleton<TafsirVersePlayer>(verses);
  locator.registerLazySingleton<ReminderAudio>(
    () => DefaultReminderAudio(
      verses: () => (surah, start, end) async {
        // The content of the quiz may have come since the app opened.
        await installedQuizAudioStorage();
        return locator.isRegistered<QuizAudioVerseSource>()
            ? locator<QuizAudioVerseSource>().excerpt(surah, start, end)
            : null;
      },
      coordinator: locator<AudioCoordinator>(),
      player: locator<QuizRecitationPlayer>(),
      tafsir: verses,
    ),
  );
  locator.registerSingleton<AfterListeningServices>(
    AfterListeningServices(
      tracker: tracker,
      passages: passages,
      start: StartAfterListeningUseCase(
        passages: passages,
        epreuve: locator<EpreuveRepository>(),
        rules: locator<QuizRulesRepository>(),
        texts: locator<QuizTextsRepository>(),
        progress: locator<QuizProgressRepository>(),
        clock: locator<QuizClock>(),
      ),
      complete: CompleteAfterListeningUseCase(
        passages: passages,
        clock: locator<QuizClock>(),
        tracker: tracker,
      ),
      resumeTafsir: (passage) => resumeTafsirAfterPassage(audio, passage),
      verses: verses,
    ),
  );
  unawaited(tracker.start(audio.verseCompleted));
}

/// Plays the tafsir from the verse after [passage]: in the queue still
/// loaded, else by loading the surah again with the passage's reciter.
Future<bool> resumeTafsirAfterPassage(
  AudioPlayerService audio,
  ListeningPassage passage,
) async {
  final next = passage.nextAyah;
  if (next == null) return false;
  if (await audio.playFromAyah(surah: passage.surah, ayah: next)) return true;
  final reciterId =
      passage.reciterId ??
      await locator<ReciterLocalDataSource>().getSelectedReciterId();
  try {
    if (isAutoDownloadOn()) {
      return await locator<ListeningService>().playSurah(
        reciterId: reciterId,
        surahNumber: passage.surah,
        startAyah: next,
      );
    }
    final ayahs = await locator<AudioRepository>().getAyahAudios(
      reciterId,
      passage.surah,
    );
    final start = ayahs.indexWhere((audio) => audio.ayahNumber == next);
    if (start < 0) return false;
    await audio.playSurahPlaylist(
      filePaths: [for (final audio in ayahs) audio.localPath],
      surahNumber: passage.surah,
      reciterId: reciterId,
      ayahDurations: [for (final audio in ayahs) audio.duration],
      startIndex: start,
    );
    return true;
  } catch (_) {
    return false;
  }
}

/// The lock screen and the notification settings follow the language chosen.
void applyLanguageToAudio(String languageCode) {
  // Not started yet: it will read the language by itself.
  if (!locator.isRegistered<AudioHandler>()) return;
  final handler = locator<AudioHandler>();
  if (handler is QuranAudioHandler) handler.languageCode = languageCode;
  unawaited(AudioNotificationChannel.rename(languageCode));
}

Future<void> initializeBackgroundAudio() async {
  final audioPlayerService = locator<AudioPlayerService>();
  await audioPlayerService.initialize();
  final language = (await LocalizationService.getCurrentLocale()).languageCode;
  final audioHandler = await AudioService.init(
    builder: () => QuranAudioHandler(
      audioPlayerService,
      coordinator: locator<AudioCoordinator>(),
      reciterName: locator<AudioCatalogDataSource>().nameOf,
    ),
    config: AudioServiceConfig(
      androidNotificationChannelId: AudioNotificationChannel.id,
      androidNotificationChannelName: AudioNotificationChannel.nameIn(language),
      androidNotificationIcon: 'mipmap/launcher_icon',
      androidNotificationOngoing: true,
      preloadArtwork: true,
    ),
  );
  locator.registerSingleton<AudioHandler>(audioHandler);
  unawaited(AudioNotificationChannel.rename(language));
  unawaited(initializeQuizAudioDownloads().onError((_, __) {}));
}

/// The recitation files of the quiz, or null while the `audio` pack is not
/// installed.
Future<QuizAudioStorageRepository?> installedQuizAudioStorage() async {
  try {
    await initializeQuizAudioDownloads();
  } catch (_) {
    return null;
  }
  return locator.isRegistered<QuizAudioStorageRepository>()
      ? locator<QuizAudioStorageRepository>()
      : null;
}

/// Restarts persisted quiz audio work when the audio pack is installed.
Future<void> initializeQuizAudioDownloads() async {
  if (locator.isRegistered<QuizAudioDownloadQueue>()) return;
  final store = locator<QuizContentStore>();
  final content = await store.readCurrent();
  if (content == null || !content.packIds.contains('audio')) return;
  final pack = await store.readPack(content.contentVersion, 'audio');
  final lengths = QuizRecitations.sizesIn(pack);
  final support = await getApplicationSupportDirectory();
  final keeper = locator<RecitationKeeper>();
  final recitations = QuizRecitations(
    keeper: keeper,
    service: locator<RecitationServiceDataSource>(),
    catalog: locator<AudioCatalogDataSource>(),
    chosenJuz: () async =>
        (await locator<QuizSettingsRepository>().settings()).downloadedJuz,
  );
  final cache = QuizAudioCache(
    database: await locator<DatabaseHelper>().database,
    directory: Directory(p.join(support.path, _quizAudioFolder)),
    isAllowed: recitations.isAllowed,
  );
  final source = QuizAudioVerseSource(
    client: QuizAudioDownloadClient(),
    cache: cache,
    reciterId: QuizRecitations.reciterId,
    bitrateKbps: QuizRecitations.bitrateKbps,
    addressOf: recitations.addressOf,
    expectedBytes: lengths,
  );
  locator.registerSingleton<QuizAudioCache>(cache);
  locator.registerSingleton<QuizAudioVerseSource>(source);
  final queue = QuizAudioDownloadQueue(
    database: await locator<DatabaseHelper>().database,
    network: DeviceQuizNetworkStatus(Connectivity()),
    downloadVerse: (key) async =>
        await source.verse(key.surah, key.ayah) != null,
  );
  locator.registerSingleton<QuizAudioDownloadQueue>(queue);
  final storage = QuizAudioStorageRepositoryImpl(
    cache: cache,
    queue: queue,
    lots: QuizAudioLotRefs.devineLots(pack),
    juz: QuizAudioLotRefs.juzLots(pack),
    settings: locator<QuizSettingsRepository>(),
    expectedBytes: lengths,
    reciterId: QuizRecitations.reciterId,
    bitrateKbps: QuizRecitations.bitrateKbps,
    isOffered: (surah, ayah) async =>
        await recitations.addressOf(surah, ayah) != null,
    applyKeeping: keeper.sweep,
  );
  locator.registerSingleton<QuizAudioStorageRepository>(storage);
  recitations
    ..cache = cache
    ..fetchChosen = () async {
      final settings = await locator<QuizSettingsRepository>().settings();
      final rules = await locator<QuizRulesRepository>().rules();
      await storage.fetchChosen(
        wifiOnly: settings.wifiOnly(rules.audioWifiOnlyByDefault),
      );
    };
  // What is too old does not wait for the downloads, which can be long.
  await Future.wait([keeper.add(recitations), queue.start()]);
}

bool _wasAwake = false;

/// Keeps the screen on, then puts it back as it was: the Mushaf, which
/// keeps it on too, can be open under the quiz.
/// The tafsir or a recitation of the quiz is heard, or about to be.
bool _isReciting() {
  if (locator<QuizRecitationPlayer>().isPlaying) return true;
  final tafsir = locator<AudioPlayerService>();
  return tafsir.nativePlaying &&
      tafsir.processingState != ProcessingState.completed &&
      tafsir.processingState != ProcessingState.idle;
}

Future<void> _keepAwake(bool on) async {
  if (on) _wasAwake = await WakelockPlus.enabled;
  await WakelockPlus.toggle(enable: on || _wasAwake);
}

NumbersServices _numbersServices() {
  final clock = locator<QuizClock>();
  final progress = locator<QuizProgressRepository>();
  final repository = locator<MasteryRepository>();
  final facts = locator<SurahFactsRepository>();
  final items = NumberItems(facts, locator<QuizTextsRepository>());
  return NumbersServices(
    repository: repository,
    start: StartNumbersUseCase(
      facts,
      locator<QuizRulesRepository>(),
      items,
      repository,
      progress,
      clock,
    ),
    record: RecordNumberAnswerUseCase(progress, clock, items, repository),
  );
}

MasteryServices _masteryServices() {
  final clock = locator<QuizClock>();
  final progress = locator<QuizProgressRepository>();
  final repository = locator<MasteryRepository>();
  final content = LoadMasteryContentUseCase(
    locator<EpreuveRepository>(),
    locator<QuizRulesRepository>(),
  );
  final items = MasteryItems(content, locator<QuizTextsRepository>());
  final load = LoadMasteryUseCase(
    content,
    locator<SurahFactsRepository>(),
    repository,
    progress,
    clock,
  );
  return MasteryServices(
    repository: repository,
    content: content,
    load: load,
    prayer: LoadPrayerGoalUseCase(load, locator<QuizRulesRepository>()),
    start: StartMasteryUseCase(content, items, repository, progress, clock),
    record: RecordVerseAnswerUseCase(progress, clock, items, repository),
    audio: () =>
        locator.isRegistered<ReminderAudio>() ? locator<ReminderAudio>() : null,
    sounds: SurahSoundRepositoryImpl(
      locator<AudioLocalDataSource>(),
      locator<WolofOnlyAudioDataSource>(),
      locator<AudioDownloadQueueService>(),
      imamId: locator<ReciterLocalDataSource>().imamId,
      wolofBytes: (surah) =>
          locator<AudioCatalogDataSource>().bytesOf(wolofArchiveId, surah),
    ),
    clips: DefaultQuizClipPlayer(
      coordinator: locator<AudioCoordinator>(),
      player: locator<QuizRecitationPlayer>(),
    ),
  );
}

/// After a restoration: a new phone was never asked for its permission to
/// send the reminders that were on.
Future<void> _resumeReminders(SharedPreferences prefs) async {
  final quiz = await locator<QuizSettingsRepository>().settings();
  final reading = prefs.getBool('reading_reminders_enabled') ?? false;
  if (quiz.reminderEnabled || reading) {
    await locator<AppNotifications>().requestPermission();
  }
  await locator<SyncQuizReminderUseCase>()();
}
