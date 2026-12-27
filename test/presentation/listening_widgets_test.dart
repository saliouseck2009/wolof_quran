import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/core/services/listening_service.dart';
import 'package:wolof_quran/data/models/downloaded_surah.dart';
import 'package:wolof_quran/domain/entities/arriving_audio.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';
import 'package:wolof_quran/domain/entities/ayah_range.dart';
import 'package:wolof_quran/domain/entities/reciter.dart';
import 'package:wolof_quran/domain/repositories/audio_availability_repository.dart';
import 'package:wolof_quran/domain/repositories/audio_repository.dart';
import 'package:wolof_quran/domain/repositories/download_repository.dart';
import 'package:wolof_quran/domain/repositories/listening_repository.dart';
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
import 'package:wolof_quran/presentation/cubits/audio_management_cubit.dart';
import 'package:wolof_quran/presentation/cubits/ayah_playback_cubit.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/cubits/surah_mini_player_cubit.dart';
import 'package:wolof_quran/presentation/utils/download_network_guard.dart';
import 'package:wolof_quran/presentation/utils/listening.dart';
import 'package:wolof_quran/presentation/widgets/audio/listening_notice.dart';
import 'package:wolof_quran/presentation/widgets/ayah_play_button.dart';
import 'package:wolof_quran/presentation/widgets/settings/mobile_data_settings_item.dart';
import 'package:wolof_quran/presentation/widgets/surah_detail/surah_detail_play_button.dart';
import 'package:wolof_quran/service_locator.dart';

import '../support/fake_audio_platform.dart';

/// What came is there; what did not is stopped by [block].
class _FakeListeningRepository implements ListeningRepository {
  @override
  bool isOn = true;
  @override
  bool isMobileDataAllowed = false;

  FetchBlock? block;
  Completer<void>? held;
  final opened = <String>[];

  /// Who can still be downloaded, once some voices are closed.
  String? onlyOpen;
  final heardWith = <String>[];
  Set<int> complete = {};

  @override
  Future<void> allowMobileData(bool isAllowed) async =>
      isMobileDataAllowed = isAllowed;

  @override
  Future<void> prepare(String reciterId, int surah) async {}

  @override
  bool needsAnswer(int bytes) => false;

  @override
  Future<Set<int>> completeSurahs(String reciterId) async => complete;

  @override
  Future<ArrivingAudio> open(
    String reciterId,
    int surah, {
    AudioMode? mode,
    Set<int>? ayahs,
    int from = 0,
  }) async {
    opened.add('$surah: ${ayahs?.join(',')}');
    heardWith.add(reciterId);
    if (onlyOpen != null && onlyOpen != reciterId) {
      throw const FetchException(FetchBlock.closed);
    }
    if (block case final block?) throw FetchException(block);
    return _Arriving(held?.future ?? Future.value());
  }

  @override
  Future<List<AyahAudio>> versesThere(
    String reciterId,
    int surah, {
    AudioMode? mode,
    Set<int>? ayahs,
  }) async => [
    for (final ayah in ayahs ?? const {1, 2})
      AyahAudio(
        surahNumber: surah,
        ayahNumber: ayah,
        reciterId: reciterId,
        localPath: '/$reciterId/$surah-$ayah.mp3',
        duration: const Duration(seconds: 5),
      ),
  ];
}

class _Arriving extends Fake implements ArrivingAudio {
  _Arriving(this.done);

  @override
  final Future<void> done;
  @override
  int get missingBytes => 3000000;
  @override
  FetchBlock? get block => null;
  @override
  Stream<FetchBlock?> get blocks => const Stream.empty();
  @override
  Stream<void> get progress => const Stream.empty();
  @override
  void start() {}
  @override
  void leave() {}
  @override
  void cancel() {}
}

class _FakeAudioRepository extends Fake implements AudioRepository {}

class _FakeDownloadRepository extends Fake implements DownloadRepository {
  @override
  Future<List<DownloadedSurah>> getDownloadedSurahs(String reciterId) async =>
      const [];
}

class _FakeAvailabilityRepository extends Fake
    implements AudioAvailabilityRepository {}

class _SettingsCubit extends QuranSettingsCubit {
  _SettingsCubit(String reciterId) {
    emit(
      state.copyWith(
        selectedReciter: Reciter(
          id: reciterId,
          name: reciterId,
          arabicName: 'x',
        ),
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FakeAudioPlatform();

  late _FakeListeningRepository repository;
  late SurahMiniPlayerCubit miniPlayer;
  late ListeningService listening;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AudioPlayerService().initialize();
    await AudioPlayerService().stop();
    locator.registerSingleton<AudioRepository>(_FakeAudioRepository());
    addTearDown(() => locator.unregister<AudioRepository>());
    repository = _FakeListeningRepository();
    listening = ListeningService(
      player: AudioPlayerService(),
      repository: repository,
      audio: _FakeAudioRepository(),
    );
    miniPlayer = SurahMiniPlayerCubit(
      audioPlayerService: AudioPlayerService(),
      downloadRepository: _FakeDownloadRepository(),
      audioRepository: _FakeAudioRepository(),
      listening: listening,
    );
  });

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    String reciterId = 'imamsarr',
  }) async {
    final audio = AudioManagementCubit(
      downloadSurahAudioUseCase: DownloadSurahAudioUseCase(
        _FakeAudioRepository(),
      ),
      getSurahAudioStatusUseCase: GetSurahAudioStatusUseCase(
        _FakeAudioRepository(),
      ),
      getAyahAudiosUseCase: GetAyahAudiosUseCase(_FakeAudioRepository()),
      audioPlayerService: AudioPlayerService(),
      downloadRepository: _FakeDownloadRepository(),
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<QuranSettingsCubit>(
            create: (_) => _SettingsCubit(reciterId),
          ),
          BlocProvider<AudioManagementCubit>.value(value: audio),
          BlocProvider<SurahMiniPlayerCubit>.value(value: miniPlayer),
          BlocProvider(
            create: (_) => AudioAvailabilityCubit(
              refreshAudioAvailabilityUseCase: RefreshAudioAvailabilityUseCase(
                _FakeAvailabilityRepository(),
              ),
              getCachedAudioAvailabilityUseCase:
                  GetCachedAudioAvailabilityUseCase(
                    _FakeAvailabilityRepository(),
                  ),
              markAudioUpdatesSeenUseCase: MarkAudioUpdatesSeenUseCase(
                _FakeAvailabilityRepository(),
              ),
            ),
          ),
          BlocProvider(
            create: (_) => SurahDownloadStatusBloc(
              getDownloadedSurahsUseCase: GetDownloadedSurahsUseCase(
                _FakeDownloadRepository(),
              ),
            ),
          ),
          BlocProvider(
            create: (_) => AyahPlaybackCubit(
              audioPlayerService: AudioPlayerService(),
              audioManagementCubit: audio,
              listening: listening,
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: Center(child: child)),
        ),
      ),
    );
    await tester.pump();
  }

  group('a verse that is not on the phone', () {
    const button = AyahPlayButton(
      surahNumber: 2,
      ayahNumber: 255,
      label: 'Écouter',
    );

    testWidgets('comes alone at the first touch, without any question', (
      tester,
    ) async {
      repository.held = Completer();
      await pump(tester, button);
      await tester.tap(find.text('Écouter'));
      await tester.pump();
      expect(repository.opened, ['2: 255']);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      repository.held!.complete();
      // The player reads its preferences and its files for real.
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => pumpEventQueue());
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(AudioPlayerService().currentPlayingAudio?.verseNumber, 255);
    });

    testWidgets('touched again while it comes, is not played', (tester) async {
      repository.held = Completer();
      await pump(tester, button);
      await tester.tap(find.text('Écouter'));
      await tester.pump();
      await tester.tap(find.text('Écouter'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      repository.held!.complete();
      await tester.pump(const Duration(milliseconds: 100));
      expect(AudioPlayerService().currentPlayingAudio, isNull);
    });

    testWidgets('without a connection, says that one is needed', (
      tester,
    ) async {
      repository.block = FetchBlock.offline;
      await pump(tester, button);
      await tester.tap(find.text('Écouter'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('Il faut une connexion pour écouter la suite.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });
  });

  testWidgets('a surah that is not on the phone is heard at the first touch', (
    tester,
  ) async {
    const button = SurahPlayButton(surahNumber: 36, surahName: 'Ya-Sin');
    repository.block = FetchBlock.offline;
    await pump(tester, button);
    await tester.pump();
    expect(find.text('Télécharger pour lire'), findsNothing);
    await tester.tap(find.text('Lire la Sourate'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(repository.opened, ['36: null']);
    expect(find.textContaining('Il faut une connexion'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  group('a voice that is no longer offered', () {
    const question = 'Écouter avec Imam Sarr';
    setUp(() => repository.onlyOpen = 'imamsarr');

    for (final (name, button, label) in const [
      (
        'a surah',
        SurahPlayButton(surahNumber: 36, surahName: 'Ya-Sin'),
        'Lire la Sourate',
      ),
      (
        'a verse',
        AyahPlayButton(surahNumber: 2, ayahNumber: 255, label: 'Écouter'),
        'Écouter',
      ),
    ]) {
      testWidgets('$name: offers Imam Sarr for this time', (tester) async {
        await pump(tester, button, reciterId: 'basfar');
        await tester.pump();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(
          find.textContaining("n'est plus proposée pour le moment"),
          findsOneWidget,
        );
        await tester.tap(find.text('Annuler'));
        await tester.pumpAndSettle();
        expect(repository.heardWith, ['basfar']);

        // Then the block of the fake ends the second listening.
        repository.block = FetchBlock.offline;
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(question));
        await tester.pump(const Duration(milliseconds: 500));
        expect(repository.heardWith, ['basfar', 'basfar', 'imamsarr']);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('selected_reciter_id'), isNull);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      });
    }
  });

  testWidgets('closed from a distance, it is downloaded first, as before', (
    tester,
  ) async {
    repository.isOn = false;
    await pump(
      tester,
      const SurahPlayButton(surahNumber: 36, surahName: 'Ya-Sin'),
    );
    await tester.pump();
    expect(find.text('Télécharger pour lire'), findsOneWidget);
    expect(repository.opened, isEmpty);
  });

  testWidgets('mobile data are asked for with their weight', (tester) async {
    bool? answer;
    await pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              answer = await DownloadNetworkGuard.confirmListening(
                context,
                bytes: 12300000,
              ),
          child: const Text('ask'),
        ),
      ),
    );
    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
    expect(find.textContaining('13 Mo vont passer'), findsOneWidget);
    expect(find.textContaining('Au-dessus de 20 Mo'), findsOneWidget);
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(answer, isTrue);
  });

  testWidgets('verses of several surahs are waited for, and can be given up', (
    tester,
  ) async {
    repository.held = Completer();
    AyahRangePlaybackResult? result;
    await pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showFetching(
            context,
            (onProgress, cancelled) => miniPlayer.listenToRange(
              reciterId: 'imamsarr',
              range: const AyahRange(
                startSurah: 1,
                startAyah: 6,
                endSurah: 2,
                endAyah: 2,
              ),
              onProgress: onProgress,
              cancelled: cancelled,
            ),
          ),
          child: const Text('play'),
        ),
      ),
    );
    await tester.tap(find.text('play'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(repository.opened, ['1: 6,7', '2: 1,2']);
    expect(find.text("Préparation de l'audio…"), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text("Préparation de l'audio…"), findsNothing);
    expect(result, AyahRangePlaybackResult.superseded);
    expect(AudioPlayerService().currentPlayingAudio, isNull);
  });

  group('the player says why the next verse does not come', () {
    Future<void> show(
      WidgetTester tester,
      FetchBlock? block, {
      bool isWaiting = true,
    }) => pump(
      tester,
      ListeningNotice(
        state: miniPlayer.state.copyWith(
          listening: () => ListeningStatus(
            reciterId: 'imamsarr',
            surahNumber: 2,
            isWaiting: isWaiting,
            block: block,
            missingBytes: 44100000,
          ),
        ),
      ),
    );

    testWidgets('no connection: it goes on by itself', (tester) async {
      await show(tester, FetchBlock.offline);
      expect(find.textContaining('Il faut une connexion'), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
      // Nothing to say while there are verses left to hear.
      await show(tester, FetchBlock.offline, isWaiting: false);
      expect(find.byType(Text), findsNothing);
      await show(tester, null);
      expect(find.byType(Text), findsNothing);
    });

    testWidgets('mobile data: the weight, and a button to agree', (
      tester,
    ) async {
      await show(tester, FetchBlock.mobileData, isWaiting: false);
      expect(
        find.text('La suite demande 45 Mo de données mobiles.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Continuer'));
      await tester.pump();
      expect(repository.isMobileDataAllowed, isTrue);
    });

    testWidgets('no room left: it can be tried again', (tester) async {
      await show(tester, FetchBlock.noSpace);
      expect(find.text('Espace de stockage insuffisant'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
    });
  });

  testWidgets('the answer about mobile data changes in the settings', (
    tester,
  ) async {
    locator.registerSingleton<ListeningRepository>(repository);
    addTearDown(() => locator.unregister<ListeningRepository>());
    await pump(tester, const MobileDataSettingsItem());
    await tester.tap(find.text('Écouter avec les données mobiles'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(repository.isMobileDataAllowed, isTrue);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    repository.isOn = false;
    expect(MobileDataSettingsItem.isAvailable, isFalse);
  });

  test('the surahs the app fetched whole can follow one another', () async {
    repository.complete = {3, 1};
    await miniPlayer.refreshQueueForReciter('imamsarr');
    expect(miniPlayer.state.downloadedQueue, [1, 3]);
    repository.isOn = false;
    await miniPlayer.refreshQueueForReciter('imamsarr');
    expect(miniPlayer.state.downloadedQueue, isEmpty);
  });
}
