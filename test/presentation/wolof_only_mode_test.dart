import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/core/services/quran_audio_handler.dart';
import 'package:wolof_quran/data/datasources/reciter_local_data_source.dart';
import 'package:wolof_quran/data/repositories/reciter_repository_impl.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';
import 'package:wolof_quran/domain/entities/ayah_range.dart';
import 'package:wolof_quran/domain/entities/reciter.dart';
import 'package:wolof_quran/domain/repositories/audio_repository.dart';
import 'package:wolof_quran/domain/repositories/download_repository.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/cubits/surah_mini_player_cubit.dart';
import 'package:wolof_quran/presentation/widgets/audio/surah_fullscreen_player.dart';
import 'package:wolof_quran/presentation/widgets/audio/surah_mini_player_overlay.dart';
import 'package:wolof_quran/presentation/widgets/ayah_range_play_sheet.dart';
import 'package:wolof_quran/presentation/widgets/reciter_list/reciter_list_item.dart';

import '../support/fake_audio_platform.dart';

const _reciter = Reciter(
  id: 'imamsarr',
  name: 'Imam Sarr',
  arabicName: 'إمام سار',
  modes: [AudioMode.arabicAndWolof, AudioMode.wolofOnly],
);

/// Follows the setting, as the one of the app does.
class _AudioRepository extends Fake implements AudioRepository {
  _AudioRepository(this.reciters);

  final ReciterRepositoryImpl reciters;

  @override
  Future<List<AyahAudio>> getAyahAudios(
    String reciterId,
    int surah, {
    AudioMode? mode,
  }) async {
    final wolofOnly =
        (mode ?? await reciters.modeOf(reciterId)) == AudioMode.wolofOnly;
    return [
      for (var ayah = wolofOnly ? 1 : 0; ayah <= 7; ayah++)
        AyahAudio(
          surahNumber: surah,
          ayahNumber: ayah,
          reciterId: reciterId,
          localPath: '/${wolofOnly ? 'wolof_only' : 'whole'}/001-00$ayah.mp3',
          duration: const Duration(seconds: 10),
        ),
    ];
  }
}

class _DownloadRepository extends Fake implements DownloadRepository {
  @override
  Future<Never> getDownloadedSurahs(String reciterId) async =>
      throw UnimplementedError();
}

class _MiniPlayerCubit extends SurahMiniPlayerCubit {
  _MiniPlayerCubit({
    required super.audioPlayerService,
    required super.downloadRepository,
    required super.audioRepository,
  });

  @override
  Future<void> refreshQueueForReciter(String reciterId) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final phone = FakeAudioPlatform();
  final service = AudioPlayerService();
  late ReciterRepositoryImpl reciters;
  late QuranSettingsCubit settings;
  late SurahMiniPlayerCubit player;
  late StreamSubscription<void> following;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'selected_reciter_id': _reciter.id,
    });
    await service.initialize();
    await service.stop();
    reciters = ReciterRepositoryImpl(ReciterLocalDataSource());
    settings = QuranSettingsCubit(reciterRepository: reciters)
      ..loadReciterFromPrefs([_reciter]);
    player = _MiniPlayerCubit(
      audioPlayerService: service,
      downloadRepository: _DownloadRepository(),
      audioRepository: _AudioRepository(reciters),
    );
    // What the listener of main.dart does.
    following = settings.stream
        .map((state) => state.audioMode)
        .distinct()
        .skip(1)
        .listen((_) => player.reloadAudio());
    await pumpEventQueue();
  });

  tearDown(() async {
    await following.cancel();
    await player.close();
    await settings.close();
  });

  Future<void> playSurah() async {
    final audios = await _AudioRepository(
      reciters,
    ).getAyahAudios(_reciter.id, 1);
    unawaited(
      service.playSurahPlaylist(
        filePaths: [for (final audio in audios) audio.localPath],
        ayahDurations: [for (final audio in audios) audio.duration],
        surahNumber: 1,
        reciterId: _reciter.id,
      ),
    );
    await pumpEventQueue();
  }

  Widget app(Widget child, {String? font}) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: settings),
      BlocProvider.value(value: player),
    ],
    child: MaterialApp(
      theme: ThemeData(fontFamily: font),
      locale: const Locale('fr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: child),
    ),
  );

  group('the setting', () {
    test('is « Arabe et wolof » at first, then kept', () async {
      expect(settings.state.audioMode, AudioMode.arabicAndWolof);

      await settings.updateAudioMode(_reciter, AudioMode.wolofOnly);
      expect(settings.state.audioMode, AudioMode.wolofOnly);

      final reopened = QuranSettingsCubit(reciterRepository: reciters)
        ..loadReciterFromPrefs([_reciter]);
      await pumpEventQueue();
      expect(reopened.state.audioMode, AudioMode.wolofOnly);
      await reopened.close();

      await settings.updateAudioMode(_reciter, AudioMode.arabicAndWolof);
      expect(await reciters.modeOf(_reciter.id), AudioMode.arabicAndWolof);
    });

    test('changes what is being heard, and what comes next', () async {
      await playSurah();
      await phone.goTo(3);
      await pumpEventQueue();
      expect(player.state.mode, AudioMode.arabicAndWolof);

      await settings.updateAudioMode(_reciter, AudioMode.wolofOnly);
      await pumpEventQueue();
      expect(player.state.mode, AudioMode.wolofOnly);
      expect(service.currentPlayingAudio!.verseNumber, 3);
      expect(phone.loads.last.files, hasLength(7));
      expect(phone.loads.last.files.first, '/wolof_only/001-001.mp3');

      final result = await player
          .playAyahRange(
            reciterId: _reciter.id,
            range: const AyahRange(
              startSurah: 1,
              startAyah: 5,
              endSurah: 1,
              endAyah: 5,
            ),
          )
          .timeout(
            const Duration(seconds: 1),
            onTimeout: () {
              return AyahRangePlaybackResult
                  .started; // the play itself never ends
            },
          );
      expect(result, AyahRangePlaybackResult.started);
      expect(phone.loads.last.files, ['/wolof_only/001-005.mp3']);
    });

    test('is told by the notification', () async {
      final handler = QuranAudioHandler(service);
      addTearDown(handler.dispose);
      await pumpEventQueue();
      await playSurah();
      expect(handler.mediaItem.value!.artist, 'Imam Sarr');

      await settings.updateAudioMode(_reciter, AudioMode.wolofOnly);
      await pumpEventQueue();
      expect(handler.mediaItem.value!.artist, 'Imam Sarr · Wolof seul');
    });

    test('the notification carries the name of the app, in the language chosen '
        'even while listening', () async {
      final handler = QuranAudioHandler(service);
      addTearDown(handler.dispose);
      await pumpEventQueue();
      await playSurah();
      expect(handler.mediaItem.value!.album, 'Coran Wolof');

      // What is being heard is not published again for a change of language.
      final published = <Object?>[];
      final subscription = handler.mediaItem.skip(1).listen(published.add);
      addTearDown(subscription.cancel);
      handler.languageCode = 'en';
      await pumpEventQueue();
      expect(published, isEmpty);

      await settings.updateAudioMode(_reciter, AudioMode.wolofOnly);
      await pumpEventQueue();
      expect(handler.mediaItem.value!.album, 'Wolof Quran');
    });
  });

  group('the list of reciters', () {
    Widget item(Reciter reciter, {bool isSelected = true}) => app(
      BlocBuilder<QuranSettingsCubit, QuranSettingsState>(
        builder: (context, state) => ReciterListItem(
          reciter: reciter,
          isSelected: isSelected,
          unreadNewCount: 0,
          onSelect: () {},
          onOpenChapters: () => fail('the page of the surahs opened'),
          onOpenUpdates: () {},
          mode: state.audioModeOf(reciter.id),
          onModeChanged: (mode) => settings.updateAudioMode(reciter, mode),
        ),
      ),
    );

    AudioMode shown(WidgetTester tester) => tester
        .widget<SegmentedButton<AudioMode>>(
          find.byType(SegmentedButton<AudioMode>),
        )
        .selected
        .single;

    testWidgets('has a choice under the one selected, with an explanation', (
      tester,
    ) async {
      await tester.pumpWidget(item(_reciter));
      expect(find.text('Arabe et wolof'), findsOneWidget);
      expect(shown(tester), AudioMode.arabicAndWolof);

      await tester.tap(find.text('Wolof seul'));
      await tester.pumpAndSettle();
      expect(shown(tester), AudioMode.wolofOnly);
      expect(
        find.text('Écouter la traduction sans la récitation en arabe'),
        findsOneWidget,
      );
      expect(await reciters.modeOf(_reciter.id), AudioMode.wolofOnly);

      await tester.pumpWidget(item(_reciter, isSelected: false));
      expect(find.byType(SegmentedButton<AudioMode>), findsNothing);
    });

    testWidgets('has none for a reciter heard in one way', (tester) async {
      await tester.pumpWidget(
        item(const Reciter(id: 'other', name: 'Other', arabicName: 'x')),
      );
      expect(find.byType(SegmentedButton<AudioMode>), findsNothing);
    });
  });

  group('the list of reciters, once the recordings are separate', () {
    Widget item(Reciter reciter, {bool isSelected = false}) => app(
      ReciterListItem(
        reciter: reciter,
        isSelected: isSelected,
        unreadNewCount: 0,
        onSelect: () {},
        onOpenChapters: () {},
        onOpenUpdates: () {},
      ),
    );

    testWidgets('says that Imam Sarr is in Wolof', (tester) async {
      await tester.pumpWidget(
        item(
          const Reciter(
            id: wolofArchiveId,
            name: 'Imam Sarr',
            arabicName: 'x',
            modes: [AudioMode.wolofOnly],
          ),
        ),
      );
      expect(
        find.text('Écouter la traduction sans la récitation en arabe'),
        findsOneWidget,
      );
      expect(find.text('Disponible'), findsOneWidget);
    });

    testWidgets('a closed voice can still be chosen', (tester) async {
      const closed = Reciter(
        id: 'basfar',
        name: 'Basfar',
        arabicName: 'x',
        isClosed: true,
      );
      await tester.pumpWidget(item(closed));
      expect(find.text("N'est plus proposé"), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);

      await tester.pumpWidget(item(closed, isSelected: true));
      expect(find.text("N'est plus proposé"), findsOneWidget);
    });
  });

  group('the full-screen player', () {
    Future<void> open(WidgetTester tester, {Size? size, String? font}) async {
      tester.view.physicalSize = size ?? const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(playSurah);
      player.openFullscreen();
      await tester.pumpWidget(app(const SurahFullscreenPlayer(), font: font));
      await tester.pump();
    }

    testWidgets('its button says and changes the setting', (tester) async {
      await open(tester);
      expect(find.text('Arabe et wolof'), findsOneWidget);

      await tester.tap(find.text('Arabe et wolof'));
      await tester.runAsync(pumpEventQueue);
      await tester.pump();
      expect(find.text('Wolof seul'), findsOneWidget);
      expect(settings.state.audioMode, AudioMode.wolofOnly);
      expect(service.currentPlayingAudio!.wolofOnly, isTrue);

      await tester.tap(find.text('Wolof seul'));
      await tester.runAsync(pumpEventQueue);
      await tester.pump();
      expect(find.text('Arabe et wolof'), findsOneWidget);
      expect(service.currentPlayingAudio!.wolofOnly, isFalse);
      await tester.runAsync(service.stop);
    });

    testWidgets('fits a small phone with large texts', (tester) async {
      // The usual font of the tests is far wider than a real one.
      final fonts = FontLoader('Poppins')
        ..addFont(rootBundle.load('fonts/Poppins-Medium.ttf'));
      await tester.runAsync(fonts.load);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await open(tester, size: const Size(320, 568), font: 'Poppins');
      expect(tester.takeException(), isNull);
      final button = find.widgetWithText(TextButton, 'Arabe et wolof');
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      await tester.runAsync(service.stop);
    });
  });

  testWidgets('the open mini player says « Wolof seul » in this mode only', (
    tester,
  ) async {
    await tester.runAsync(playSurah);
    player.expand();
    await tester.pumpWidget(app(const SurahMiniPlayerOverlay()));
    await tester.pump();
    expect(find.textContaining('Wolof seul'), findsNothing);

    await tester.runAsync(() async {
      await settings.updateAudioMode(_reciter, AudioMode.wolofOnly);
      await pumpEventQueue();
    });
    await tester.pump();
    expect(find.textContaining('Wolof seul'), findsOneWidget);

    player.collapse();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(); // The panel is gone once its animation has ended.
    expect(find.textContaining('Wolof seul'), findsNothing);
    await tester.runAsync(service.stop);
  });

  group('the sheet of a verse', () {
    Future<List<AyahRange?>> open(
      WidgetTester tester, {
      required bool wolofOnly,
    }) async {
      final results = <AyahRange?>[];
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await showAyahRangePlaySheet(
                  context,
                  surahNumber: 2,
                  ayahNumber: 255,
                  wolofOnly: wolofOnly,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return results;
    }

    testWidgets('plays this verse alone, and says it is in Wolof', (
      tester,
    ) async {
      final results = await open(tester, wolofOnly: true);
      expect(find.text('Lire 32 versets en wolof'), findsOneWidget);

      await tester.tap(find.text('Ce verset'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lire 1 verset en wolof'));
      await tester.pumpAndSettle();
      expect(results, const [
        AyahRange(startSurah: 2, startAyah: 255, endSurah: 2, endAyah: 255),
      ]);
    });

    testWidgets('says nothing more with the Arabic', (tester) async {
      await open(tester, wolofOnly: false);
      await tester.tap(find.text('Ce verset'));
      await tester.pumpAndSettle();
      expect(find.text('Lire 1 verset'), findsOneWidget);
    });
  });
}
