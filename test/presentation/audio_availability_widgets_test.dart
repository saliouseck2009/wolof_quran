import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/core/services/audio_download_queue_service.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/data/models/downloaded_surah.dart';
import 'package:wolof_quran/domain/entities/audio_availability_snapshot.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';
import 'package:wolof_quran/domain/entities/queued_audio_download_task.dart';
import 'package:wolof_quran/domain/entities/reciter.dart';
import 'package:wolof_quran/domain/entities/surah_audio_status.dart';
import 'package:wolof_quran/domain/repositories/audio_availability_repository.dart';
import 'package:wolof_quran/domain/repositories/audio_repository.dart';
import 'package:wolof_quran/domain/repositories/download_queue_repository.dart';
import 'package:wolof_quran/domain/repositories/download_repository.dart';
import 'package:wolof_quran/domain/usecases/download_surah_audio_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_ayah_audios_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_cached_audio_availability_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_downloaded_surahs_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_surah_audio_status_usecase.dart';
import 'package:wolof_quran/domain/usecases/mark_audio_updates_seen_usecase.dart';
import 'package:wolof_quran/domain/usecases/refresh_audio_availability_usecase.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/blocs/surah_download_status_bloc.dart';
import 'package:wolof_quran/presentation/cubits/audio_availability_cubit.dart';
import 'package:wolof_quran/presentation/cubits/audio_download_queue_cubit.dart';
import 'package:wolof_quran/presentation/cubits/audio_management_cubit.dart';
import 'package:wolof_quran/presentation/cubits/ayah_playback_cubit.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/cubits/surah_detail_cubit.dart';
import 'package:wolof_quran/presentation/utils/download_network_guard.dart';
import 'package:wolof_quran/presentation/widgets/audio_download_to_play_modal.dart';
import 'package:wolof_quran/presentation/widgets/ayah_play_button.dart';
import 'package:wolof_quran/presentation/widgets/daily_inspiration_share_modal.dart';
import 'package:wolof_quran/presentation/widgets/quran_settings/quran_settings_menu.dart';
import 'package:wolof_quran/presentation/widgets/reciter_chapters/chapter_card.dart';
import 'package:wolof_quran/presentation/widgets/surah_detail/surah_detail_app_bar.dart';
import 'package:wolof_quran/presentation/widgets/surah_detail/surah_detail_play_button.dart';
import 'package:wolof_quran/service_locator.dart';

class _InMemoryAudioAvailabilityRepository
    implements AudioAvailabilityRepository {
  final Map<String, AudioAvailabilitySnapshot> _storage;

  _InMemoryAudioAvailabilityRepository(List<AudioAvailabilitySnapshot> values)
    : _storage = {for (final value in values) value.reciterId: value};

  @override
  Future<AudioAvailabilitySnapshot?> getCachedSnapshot(String reciterId) async {
    return _storage[reciterId];
  }

  @override
  Future<AudioAvailabilitySnapshot?> markUpdatesAsSeen(String reciterId) async {
    final snapshot = _storage[reciterId];
    if (snapshot == null) {
      return null;
    }
    final updated = snapshot.copyWith(unreadNewSurahs: const []);
    _storage[reciterId] = updated;
    return updated;
  }

  @override
  Future<AudioAvailabilitySnapshot> refreshSnapshot(
    String reciterId, {
    bool force = false,
    Duration ttl = const Duration(hours: 6),
  }) async {
    final snapshot = _storage[reciterId];
    if (snapshot == null) {
      throw Exception('Missing snapshot');
    }
    return snapshot;
  }
}

class _FakeAudioRepository implements AudioRepository {
  @override
  Future<bool> releaseWolof(String reciterId, int surahNumber) async => false;

  @override
  Future<void> deleteSurahAudio(String reciterId, int surahNumber) async {}

  @override
  Future<void> downloadSurahAudio(
    String reciterId,
    int surahNumber, {
    Function(double p1)? onProgress,
  }) async {}

  @override
  Future<List<AyahAudio>> getAyahAudios(
    String reciterId,
    int surahNumber, {
    AudioMode? mode,
  }) {
    return Future.value(const []);
  }

  @override
  Future<List<int>> getDownloadedSurahs(String reciterId) {
    return Future.value(const []);
  }

  @override
  Future<String> getSurahAudioPath(String reciterId, int surahNumber) {
    return Future.value('');
  }

  @override
  Future<void> warmUpAyahDurations(String reciterId, int surahNumber) async {}

  @override
  Future<SurahAudioStatus> getSurahAudioStatus(
    String reciterId,
    int surahNumber,
  ) {
    return Future.value(
      SurahAudioStatus(reciterId: reciterId, surahNumber: surahNumber),
    );
  }

  @override
  Future<bool> isSurahAudioDownloaded(String reciterId, int surahNumber) {
    return Future.value(false);
  }
}

class _FakeDownloadRepository implements DownloadRepository {
  final Set<String> _activeDownloads = <String>{};

  String _key(String reciterId, int surahNumber) => '${reciterId}_$surahNumber';

  @override
  bool tryStartSurahDownload(String reciterId, int surahNumber) {
    final key = _key(reciterId, surahNumber);
    if (_activeDownloads.contains(key)) {
      return false;
    }
    _activeDownloads.add(key);
    return true;
  }

  @override
  void finishSurahDownload(String reciterId, int surahNumber) {
    _activeDownloads.remove(_key(reciterId, surahNumber));
  }

  @override
  bool isSurahDownloadInProgress(String reciterId, int surahNumber) {
    return _activeDownloads.contains(_key(reciterId, surahNumber));
  }

  @override
  Future<DownloadedSurah?> getDownloadedSurah(
    String reciterId,
    int surahNumber,
  ) {
    return Future.value(null);
  }

  @override
  Future<List<DownloadedSurah>> getDownloadedSurahs(String reciterId) {
    return Future.value(const []);
  }

  @override
  Future<Map<String, int>> getDownloadStats(String reciterId) {
    return Future.value({'total': 0, 'completed': 0});
  }

  @override
  Future<bool> isSurahDownloaded(String reciterId, int surahNumber) {
    return Future.value(false);
  }

  @override
  Future<void> markSurahAsDownloaded(
    String reciterId,
    int surahNumber,
    String filePath,
  ) async {}

  @override
  Future<void> markSurahAsInProgress(
    String reciterId,
    int surahNumber,
    String filePath,
  ) async {}

  @override
  Future<void> removeSurahDownload(String reciterId, int surahNumber) async {}
}

class _EmptyDownloadQueueRepository implements DownloadQueueRepository {
  @override
  Future<void> clearFailed({String? reciterId}) async {}

  @override
  Future<void> enqueue(String reciterId, int surahNumber) async {}

  @override
  Future<void> enqueueTogether(
    List<({String reciterId, int surahNumber})> tasks,
  ) async {}

  @override
  Future<List<QueuedAudioDownloadTask>> getAllTasks() async => const [];

  @override
  Future<QueuedAudioDownloadTask?> getNextQueuedTask() async => null;

  @override
  Future<QueuedAudioDownloadTask?> getTask(
    String reciterId,
    int surahNumber,
  ) async => null;

  @override
  Future<List<QueuedAudioDownloadTask>> getTasksForReciter(
    String reciterId,
  ) async => const [];

  @override
  Future<void> markAsDownloading(
    String reciterId,
    int surahNumber, {
    double progress = 0,
  }) async {}

  @override
  Future<void> markAsFailed(
    String reciterId,
    int surahNumber, {
    required int attemptCount,
    required String? error,
  }) async {}

  @override
  Future<void> markAsQueued(
    String reciterId,
    int surahNumber, {
    double progress = 0,
    int? attemptCount,
    String? error,
    bool clearError = true,
  }) async {}

  @override
  Future<void> removeTask(String reciterId, int surahNumber) async {}

  @override
  Future<void> requeueInterruptedDownloads() async {}

  @override
  Future<void> updateProgress(
    String reciterId,
    int surahNumber,
    double progress,
  ) async {}
}

class _TestQuranSettingsCubit extends QuranSettingsCubit {
  void setSelectedReciter(Reciter reciter) {
    emit(state.copyWith(selectedReciter: reciter));
  }
}

class _SpyAudioManagementCubit extends AudioManagementCubit {
  int downloadCallCount = 0;
  String? lastReciterId;
  int? lastSurahNumber;

  _SpyAudioManagementCubit()
    : super(
        downloadSurahAudioUseCase: DownloadSurahAudioUseCase(
          _FakeAudioRepository(),
        ),
        getSurahAudioStatusUseCase: GetSurahAudioStatusUseCase(
          _FakeAudioRepository(),
        ),
        getAyahAudiosUseCase: GetAyahAudiosUseCase(_FakeAudioRepository()),
        audioPlayerService: AudioPlayerService(),
        downloadRepository: _FakeDownloadRepository(),
      ) {
    initialize();
  }

  @override
  Future<void> downloadSurahAudio(
    String reciterId,
    int surahNumber, {
    AudioMode? mode,
  }) async {
    downloadCallCount += 1;
    lastReciterId = reciterId;
    lastSurahNumber = surahNumber;
  }
}

class _ModalSpyAudioManagementCubit extends _SpyAudioManagementCubit {
  @override
  Future<void> refreshSurahStatus(String reciterId, int surahNumber) async {}

  @override
  bool isSurahDownloaded(String reciterId, int surahNumber) {
    return false;
  }
}

/// The recitation is there, its Wolof is not.
class _WolofMissingAudioManagementCubit extends _ModalSpyAudioManagementCubit {
  @override
  Future<({bool isMissing, int? bytes})> missingWolof(
    String reciterId,
    int surahNumber, {
    AudioMode? mode,
  }) async => (isMissing: true, bytes: 60400000);
}

class _FixedSurahDownloadStatusBloc extends SurahDownloadStatusBloc {
  _FixedSurahDownloadStatusBloc({
    required String reciterId,
    required int surahNumber,
    bool isDownloaded = false,
  }) : super(
         getDownloadedSurahsUseCase: GetDownloadedSurahsUseCase(
           _FakeDownloadRepository(),
         ),
       ) {
    emit(
      SurahDownloadStatusLoaded(
        isDownloaded: isDownloaded,
        reciterId: reciterId,
        surahNumber: surahNumber,
      ),
    );
  }

  @override
  void add(SurahDownloadStatusEvent event) {
    // Keep a deterministic state in widget tests.
  }
}

Widget _buildLocalizedApp(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(
      body: BlocProvider<AudioDownloadQueueCubit>(
        create: (_) => AudioDownloadQueueCubit(
          queueService: AudioDownloadQueueService(
            queueRepository: _EmptyDownloadQueueRepository(),
            audioRepository: _FakeAudioRepository(),
            downloadRepository: _FakeDownloadRepository(),
          ),
        ),
        child: child,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    DownloadNetworkGuard.debugOverrideStatusLoader(
      () async => const [ConnectivityResult.wifi],
    );
  });

  tearDown(() {
    DownloadNetworkGuard.debugOverrideStatusLoader(null);
  });

  group('Audio availability widgets', () {
    const reciter = Reciter(
      id: 'imamsarr',
      name: 'Imam Sarr',
      arabicName: 'Imam',
    );

    testWidgets('shows badge and hides it after markAsSeen', (tester) async {
      final availabilityRepository = _InMemoryAudioAvailabilityRepository([
        AudioAvailabilitySnapshot(
          reciterId: reciter.id,
          catalogVersion: 2,
          availableSurahs: const [1, 2, 3],
          unreadNewSurahs: const [2, 3],
          lastCheckedAt: DateTime.now(),
        ),
      ]);
      final availabilityCubit = AudioAvailabilityCubit(
        refreshAudioAvailabilityUseCase: RefreshAudioAvailabilityUseCase(
          availabilityRepository,
        ),
        getCachedAudioAvailabilityUseCase: GetCachedAudioAvailabilityUseCase(
          availabilityRepository,
        ),
        markAudioUpdatesSeenUseCase: MarkAudioUpdatesSeenUseCase(
          availabilityRepository,
        ),
      );
      await availabilityCubit.refreshReciter(reciter.id, force: true);

      await tester.pumpWidget(
        _buildLocalizedApp(
          BlocProvider<AudioAvailabilityCubit>.value(
            value: availabilityCubit,
            child: Builder(
              builder: (context) {
                return QuranSettingsMenu(
                  state: const QuranSettingsState(selectedReciter: reciter),
                  localizations: AppLocalizations.of(context)!,
                  onTranslationSelected: (_) {},
                  onFontSizeTap: () {},
                  onRecitersTap: () {},
                  onReadingTrackingTap: () {},
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('New (2)'), findsOneWidget);

      await availabilityCubit.markAsSeen(reciter.id);
      await tester.pumpAndSettle();

      expect(find.text('New (2)'), findsNothing);
      await availabilityCubit.close();
    });

    testWidgets('ChapterCard disables download for unavailable surah', (
      tester,
    ) async {
      final audioRepository = _FakeAudioRepository();
      if (locator.isRegistered<AudioRepository>()) {
        locator.unregister<AudioRepository>();
      }
      locator.registerLazySingleton<AudioRepository>(() => audioRepository);
      final audioManagementCubit = AudioManagementCubit(
        downloadSurahAudioUseCase: DownloadSurahAudioUseCase(audioRepository),
        getSurahAudioStatusUseCase: GetSurahAudioStatusUseCase(audioRepository),
        getAyahAudiosUseCase: GetAyahAudiosUseCase(audioRepository),
        audioPlayerService: AudioPlayerService(),
        downloadRepository: _FakeDownloadRepository(),
      )..initialize();

      await tester.pumpWidget(
        _buildLocalizedApp(
          MultiBlocProvider(
            providers: [
              BlocProvider<AudioManagementCubit>.value(
                value: audioManagementCubit,
              ),
              BlocProvider(create: (_) => QuranSettingsCubit()),
            ],
            child: Builder(
              builder: (context) {
                final localizations = AppLocalizations.of(context)!;
                return ChapterCard(
                  reciter: reciter,
                  surahNumber: 10,
                  translation: quran.Translation.enSaheeh,
                  isDownloaded: false,
                  isAvailableRemotely: false,
                  getSurahDisplayName: (number) => 'Surah $number',
                  localizations: localizations,
                  onDownloadComplete: () {},
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
      expect(find.byIcon(Icons.download_rounded), findsNothing);
      await audioManagementCubit.close();
      if (locator.isRegistered<AudioRepository>()) {
        locator.unregister<AudioRepository>();
      }
    });

    testWidgets(
      'SurahPlayButton shows not yet available when remote surah is unavailable',
      (tester) async {
        final audioRepository = _FakeAudioRepository();
        if (locator.isRegistered<AudioRepository>()) {
          locator.unregister<AudioRepository>();
        }
        locator.registerLazySingleton<AudioRepository>(() => audioRepository);
        final audioManagementCubit = AudioManagementCubit(
          downloadSurahAudioUseCase: DownloadSurahAudioUseCase(audioRepository),
          getSurahAudioStatusUseCase: GetSurahAudioStatusUseCase(
            audioRepository,
          ),
          getAyahAudiosUseCase: GetAyahAudiosUseCase(audioRepository),
          audioPlayerService: AudioPlayerService(),
          downloadRepository: _FakeDownloadRepository(),
        )..initialize();

        final availabilityRepository = _InMemoryAudioAvailabilityRepository([
          AudioAvailabilitySnapshot(
            reciterId: reciter.id,
            catalogVersion: 2,
            availableSurahs: const [1],
            unreadNewSurahs: const [],
            lastCheckedAt: DateTime.now(),
          ),
        ]);
        final availabilityCubit = AudioAvailabilityCubit(
          refreshAudioAvailabilityUseCase: RefreshAudioAvailabilityUseCase(
            availabilityRepository,
          ),
          getCachedAudioAvailabilityUseCase: GetCachedAudioAvailabilityUseCase(
            availabilityRepository,
          ),
          markAudioUpdatesSeenUseCase: MarkAudioUpdatesSeenUseCase(
            availabilityRepository,
          ),
        );
        await availabilityCubit.refreshReciter(reciter.id, force: true);

        final quranSettingsCubit = _TestQuranSettingsCubit()
          ..setSelectedReciter(reciter);
        final surahStatusBloc = _FixedSurahDownloadStatusBloc(
          reciterId: reciter.id,
          surahNumber: 2,
        );

        await tester.pumpWidget(
          _buildLocalizedApp(
            MultiBlocProvider(
              providers: [
                BlocProvider<QuranSettingsCubit>.value(
                  value: quranSettingsCubit,
                ),
                BlocProvider<AudioManagementCubit>.value(
                  value: audioManagementCubit,
                ),
                BlocProvider<AudioAvailabilityCubit>.value(
                  value: availabilityCubit,
                ),
                BlocProvider<SurahDownloadStatusBloc>.value(
                  value: surahStatusBloc,
                ),
              ],
              child: const SurahPlayButton(
                surahNumber: 2,
                surahName: 'Al-Baqara',
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Not yet available'), findsOneWidget);
      },
    );

    testWidgets('SurahDetailAppBar shows "number - translated name"', (
      tester,
    ) async {
      if (locator.isRegistered<GetDownloadedSurahsUseCase>()) {
        locator.unregister<GetDownloadedSurahsUseCase>();
      }
      locator.registerLazySingleton<GetDownloadedSurahsUseCase>(
        () => GetDownloadedSurahsUseCase(_FakeDownloadRepository()),
      );

      final quranSettingsCubit = QuranSettingsCubit();
      final state = SurahDetailLoaded(
        surahNumber: 2,
        surahNameArabic: 'البقرة',
        surahNameEnglish: 'Al-Baqara',
        surahNameTranslated: 'The Cow',
        versesCount: 286,
        ayahs: [],
        translationSource: 'Sahih International',
      );

      await tester.pumpWidget(
        _buildLocalizedApp(
          BlocProvider<QuranSettingsCubit>.value(
            value: quranSettingsCubit,
            child: CustomScrollView(slivers: [SurahDetailAppBar(state: state)]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 - The Cow'), findsOneWidget);

      await quranSettingsCubit.close();
      if (locator.isRegistered<GetDownloadedSurahsUseCase>()) {
        locator.unregister<GetDownloadedSurahsUseCase>();
      }
    });

    testWidgets(
      'SurahPlayButton icon variant hides labels and triggers direct download',
      (tester) async {
        if (locator.isRegistered<AudioRepository>()) {
          locator.unregister<AudioRepository>();
        }
        locator.registerLazySingleton<AudioRepository>(
          () => _FakeAudioRepository(),
        );

        final audioManagementCubit = _SpyAudioManagementCubit();

        final availabilityRepository = _InMemoryAudioAvailabilityRepository([
          AudioAvailabilitySnapshot(
            reciterId: reciter.id,
            catalogVersion: 2,
            availableSurahs: const [2],
            unreadNewSurahs: const [],
            lastCheckedAt: DateTime.now(),
          ),
        ]);
        final availabilityCubit = AudioAvailabilityCubit(
          refreshAudioAvailabilityUseCase: RefreshAudioAvailabilityUseCase(
            availabilityRepository,
          ),
          getCachedAudioAvailabilityUseCase: GetCachedAudioAvailabilityUseCase(
            availabilityRepository,
          ),
          markAudioUpdatesSeenUseCase: MarkAudioUpdatesSeenUseCase(
            availabilityRepository,
          ),
        );
        await availabilityCubit.refreshReciter(reciter.id, force: true);

        final quranSettingsCubit = _TestQuranSettingsCubit()
          ..setSelectedReciter(reciter);
        final surahStatusBloc = _FixedSurahDownloadStatusBloc(
          reciterId: reciter.id,
          surahNumber: 2,
          isDownloaded: false,
        );

        await tester.pumpWidget(
          _buildLocalizedApp(
            MultiBlocProvider(
              providers: [
                BlocProvider<QuranSettingsCubit>.value(
                  value: quranSettingsCubit,
                ),
                BlocProvider<AudioManagementCubit>.value(
                  value: audioManagementCubit,
                ),
                BlocProvider<AudioAvailabilityCubit>.value(
                  value: availabilityCubit,
                ),
                BlocProvider<SurahDownloadStatusBloc>.value(
                  value: surahStatusBloc,
                ),
              ],
              child: const SurahPlayButton(
                surahNumber: 2,
                surahName: 'Al-Baqara',
                variant: SurahPlayButtonVariant.icon,
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byKey(SurahPlayButton.iconActionKey), findsOneWidget);
        expect(find.text('Download to play'), findsNothing);
        expect(find.text('Play Surah'), findsNothing);
        expect(audioManagementCubit.downloadCallCount, 0);
        final buttonFinder = find.byKey(SurahPlayButton.iconActionKey);
        final button = tester.widget<IconButton>(buttonFinder);
        expect(button.onPressed, isNotNull);
        await tester.tap(buttonFinder);
        await tester.pumpAndSettle();
        expect(audioManagementCubit.downloadCallCount, 1);
        expect(audioManagementCubit.lastReciterId, reciter.id);
        expect(audioManagementCubit.lastSurahNumber, 2);

        await quranSettingsCubit.close();
        await availabilityCubit.close();
        await audioManagementCubit.close();
        if (locator.isRegistered<AudioRepository>()) {
          locator.unregister<AudioRepository>();
        }
      },
    );

    testWidgets(
      'SurahPlayButton icon variant is disabled when surah is unavailable remotely',
      (tester) async {
        final audioRepository = _FakeAudioRepository();
        if (locator.isRegistered<AudioRepository>()) {
          locator.unregister<AudioRepository>();
        }
        locator.registerLazySingleton<AudioRepository>(() => audioRepository);

        final audioManagementCubit = AudioManagementCubit(
          downloadSurahAudioUseCase: DownloadSurahAudioUseCase(audioRepository),
          getSurahAudioStatusUseCase: GetSurahAudioStatusUseCase(
            audioRepository,
          ),
          getAyahAudiosUseCase: GetAyahAudiosUseCase(audioRepository),
          audioPlayerService: AudioPlayerService(),
          downloadRepository: _FakeDownloadRepository(),
        )..initialize();

        final availabilityRepository = _InMemoryAudioAvailabilityRepository([
          AudioAvailabilitySnapshot(
            reciterId: reciter.id,
            catalogVersion: 2,
            availableSurahs: const [1],
            unreadNewSurahs: const [],
            lastCheckedAt: DateTime.now(),
          ),
        ]);
        final availabilityCubit = AudioAvailabilityCubit(
          refreshAudioAvailabilityUseCase: RefreshAudioAvailabilityUseCase(
            availabilityRepository,
          ),
          getCachedAudioAvailabilityUseCase: GetCachedAudioAvailabilityUseCase(
            availabilityRepository,
          ),
          markAudioUpdatesSeenUseCase: MarkAudioUpdatesSeenUseCase(
            availabilityRepository,
          ),
        );
        await availabilityCubit.refreshReciter(reciter.id, force: true);

        final quranSettingsCubit = _TestQuranSettingsCubit()
          ..setSelectedReciter(reciter);
        final surahStatusBloc = _FixedSurahDownloadStatusBloc(
          reciterId: reciter.id,
          surahNumber: 2,
          isDownloaded: false,
        );

        await tester.pumpWidget(
          _buildLocalizedApp(
            MultiBlocProvider(
              providers: [
                BlocProvider<QuranSettingsCubit>.value(
                  value: quranSettingsCubit,
                ),
                BlocProvider<AudioManagementCubit>.value(
                  value: audioManagementCubit,
                ),
                BlocProvider<AudioAvailabilityCubit>.value(
                  value: availabilityCubit,
                ),
                BlocProvider<SurahDownloadStatusBloc>.value(
                  value: surahStatusBloc,
                ),
              ],
              child: const SurahPlayButton(
                surahNumber: 2,
                surahName: 'Al-Baqara',
                variant: SurahPlayButtonVariant.icon,
              ),
            ),
          ),
        );
        await tester.pump();

        final button = tester.widget<IconButton>(
          find.byKey(SurahPlayButton.iconActionKey),
        );
        expect(button.onPressed, isNull);
        expect(find.text('Not yet available'), findsNothing);
        expect(
          find.byIcon(Icons.download_for_offline_outlined),
          findsOneWidget,
        );

        await quranSettingsCubit.close();
        await availabilityCubit.close();
        await audioManagementCubit.close();
        if (locator.isRegistered<AudioRepository>()) {
          locator.unregister<AudioRepository>();
        }
      },
    );

    testWidgets(
      'AyahPlayButton opens modal and downloads surah when confirmed',
      (tester) async {
        if (locator.isRegistered<AudioRepository>()) {
          locator.unregister<AudioRepository>();
        }
        locator.registerLazySingleton<AudioRepository>(
          () => _FakeAudioRepository(),
        );

        final audioManagementCubit = _ModalSpyAudioManagementCubit();
        final availabilityRepository = _InMemoryAudioAvailabilityRepository([
          AudioAvailabilitySnapshot(
            reciterId: reciter.id,
            catalogVersion: 2,
            availableSurahs: const [2],
            unreadNewSurahs: const [],
            lastCheckedAt: DateTime.now(),
          ),
        ]);
        final availabilityCubit = AudioAvailabilityCubit(
          refreshAudioAvailabilityUseCase: RefreshAudioAvailabilityUseCase(
            availabilityRepository,
          ),
          getCachedAudioAvailabilityUseCase: GetCachedAudioAvailabilityUseCase(
            availabilityRepository,
          ),
          markAudioUpdatesSeenUseCase: MarkAudioUpdatesSeenUseCase(
            availabilityRepository,
          ),
        );
        await availabilityCubit.refreshReciter(reciter.id, force: true);

        final quranSettingsCubit = _TestQuranSettingsCubit()
          ..setSelectedReciter(reciter);
        final ayahPlaybackCubit = AyahPlaybackCubit(
          audioPlayerService: AudioPlayerService(),
          audioManagementCubit: audioManagementCubit,
        );

        // Above the app, as in main.dart: the download sheet opens on
        // its own route and reads the same cubits.
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<QuranSettingsCubit>.value(value: quranSettingsCubit),
              BlocProvider<AudioManagementCubit>.value(
                value: audioManagementCubit,
              ),
              BlocProvider<AudioAvailabilityCubit>.value(
                value: availabilityCubit,
              ),
              BlocProvider<AyahPlaybackCubit>.value(value: ayahPlaybackCubit),
            ],
            child: _buildLocalizedApp(
              const AyahPlayButton(
                surahNumber: 2,
                ayahNumber: 5,
                surahName: 'Al-Baqara',
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byIcon(Icons.play_arrow));
        await tester.pumpAndSettle();

        expect(
          find.text('Audio not available. Please download the surah first.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Download'));
        // The sheet now shows an endless progress bar: no pumpAndSettle.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(audioManagementCubit.downloadCallCount, 1);
        expect(audioManagementCubit.lastReciterId, reciter.id);
        expect(audioManagementCubit.lastSurahNumber, 2);

        await quranSettingsCubit.close();
        await availabilityCubit.close();
        await ayahPlaybackCubit.close();
        await audioManagementCubit.close();
        if (locator.isRegistered<AudioRepository>()) {
          locator.unregister<AudioRepository>();
        }
      },
    );

    testWidgets('without the Wolof, offers it or the Arabic this time', (
      tester,
    ) async {
      if (!locator.isRegistered<AudioRepository>()) {
        locator.registerSingleton<AudioRepository>(_FakeAudioRepository());
      }
      addTearDown(() => locator.unregister<AudioRepository>());
      final cubit = _WolofMissingAudioManagementCubit();
      final choices = <AudioDownloadChoice>[];
      await tester.pumpWidget(
        BlocProvider<AudioManagementCubit>.value(
          value: cubit,
          child: _buildLocalizedApp(
            Builder(
              builder: (context) => TextButton(
                onPressed: () async => choices.add(
                  await showAudioDownloadToPlayModal(
                    context: context,
                    reciterId: 'basfar',
                    surahNumber: 2,
                    surahName: 'Al-Baqara',
                    isAvailableRemotely: true,
                  ),
                ),
                child: const Text('play'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('play'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('not yet the explanation in Wolof'),
        findsOneWidget,
      );
      expect(find.text('Download the Wolof · 61 MB'), findsOneWidget);

      await tester.tap(find.text('Listen in Arabic this time'));
      await tester.pumpAndSettle();
      expect(choices, [AudioDownloadChoice.arabicThisTime]);
      expect(cubit.downloadCallCount, 0);

      await tester.tap(find.text('play'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Download the Wolof · 61 MB'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(cubit.downloadCallCount, 1);
      await cubit.close();
    });

    testWidgets(
      'sharing a video without the surah audio offers to download it first',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        if (locator.isRegistered<AudioRepository>()) {
          locator.unregister<AudioRepository>();
        }
        locator.registerLazySingleton<AudioRepository>(
          () => _FakeAudioRepository(),
        );

        final audioManagementCubit = _SpyAudioManagementCubit();
        final availabilityRepository = _InMemoryAudioAvailabilityRepository([
          AudioAvailabilitySnapshot(
            reciterId: reciter.id,
            catalogVersion: 2,
            availableSurahs: const [114],
            unreadNewSurahs: const [],
            lastCheckedAt: DateTime.now(),
          ),
        ]);
        final availabilityCubit = AudioAvailabilityCubit(
          refreshAudioAvailabilityUseCase: RefreshAudioAvailabilityUseCase(
            availabilityRepository,
          ),
          getCachedAudioAvailabilityUseCase: GetCachedAudioAvailabilityUseCase(
            availabilityRepository,
          ),
          markAudioUpdatesSeenUseCase: MarkAudioUpdatesSeenUseCase(
            availabilityRepository,
          ),
        );
        await availabilityCubit.refreshReciter(reciter.id, force: true);
        final quranSettingsCubit = _TestQuranSettingsCubit()
          ..setSelectedReciter(reciter);

        // Above the app, as in main.dart: the download sheet opens on
        // its own route and reads the same cubits.
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<QuranSettingsCubit>.value(value: quranSettingsCubit),
              BlocProvider<AudioManagementCubit>.value(
                value: audioManagementCubit,
              ),
              BlocProvider<AudioAvailabilityCubit>.value(
                value: availabilityCubit,
              ),
            ],
            child: _buildLocalizedApp(
              DailyInspirationShareModal(
                verseNumber: 2,
                arabicText: quran.getVerse(114, 2, verseEndSymbol: false),
                translation: 'The King of mankind,',
                translationSource: 'Saheeh International',
                surahName: 'An-Nas',
                surahNumber: 114,
                translationId: quran.Translation.enSaheeh,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Video'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('The video needs the recitation of this surah'),
          findsOneWidget,
        );
        expect(audioManagementCubit.downloadCallCount, 0);

        await tester.tap(find.text('Download'));
        // The sheet now shows an endless progress bar: no pumpAndSettle.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(audioManagementCubit.downloadCallCount, 1);
        expect(audioManagementCubit.lastReciterId, reciter.id);
        expect(audioManagementCubit.lastSurahNumber, 114);

        // Closing the sheet mid-download does not build the video.
        await tester.tap(find.text('Close'));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.textContaining('The video needs'), findsNothing);

        await quranSettingsCubit.close();
        await availabilityCubit.close();
        await audioManagementCubit.close();
        if (locator.isRegistered<AudioRepository>()) {
          locator.unregister<AudioRepository>();
        }
      },
    );
  });
}
