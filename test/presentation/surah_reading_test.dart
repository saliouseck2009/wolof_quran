import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/config/theme/theme.dart';
import 'package:wolof_quran/core/navigation/app_routes.dart';
import 'package:wolof_quran/core/navigation/surah_detail_arguments.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/core/services/listening_service.dart';
import 'package:wolof_quran/data/repositories/surah_place_repository.dart';
import 'package:wolof_quran/domain/entities/arriving_audio.dart';
import 'package:wolof_quran/domain/entities/bookmark.dart';
import 'package:wolof_quran/domain/entities/surah_place.dart';
import 'package:wolof_quran/domain/repositories/bookmark_repository.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/cubits/audio_management_cubit.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/cubits/surah_detail_cubit.dart';
import 'package:wolof_quran/presentation/cubits/surah_mini_player_cubit.dart';
import 'package:wolof_quran/presentation/utils/open_surahs.dart';
import 'package:wolof_quran/presentation/views/surah_detail_page.dart';
import 'package:wolof_quran/presentation/views/surah_list_page.dart';
import 'package:wolof_quran/presentation/widgets/audio/player_parts.dart';
import 'package:wolof_quran/presentation/widgets/ayah_card.dart';
import 'package:wolof_quran/presentation/widgets/home_actions_grid.dart';
import 'package:wolof_quran/presentation/widgets/surah_list/surah_card.dart';
import 'package:wolof_quran/presentation/widgets/surah_detail/surah_detail_content.dart';
import 'package:wolof_quran/presentation/widgets/surah_detail/verse_follow_button.dart';
import 'package:wolof_quran/service_locator.dart';

class _NoBookmarks extends Fake implements BookmarkRepository {
  @override
  Future<List<BookmarkedAyah>> getAllBookmarks() async => const [];
}

class _IdleAudio extends Cubit<AudioManagementState>
    implements AudioManagementCubit {
  _IdleAudio() : super(AudioManagementInitial());

  @override
  Future<void> initialize() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Says what is heard, without playing anything.
class _Player extends Cubit<SurahMiniPlayerState>
    implements SurahMiniPlayerCubit {
  _Player() : super(const SurahMiniPlayerState());

  void hear(
    int surah,
    int verse, {
    AudioPlayerState playerState = AudioPlayerState.playing,
    SurahMiniPlayerUiState uiState = SurahMiniPlayerUiState.collapsed,
    Duration position = Duration.zero,
    FetchBlock? block,
  }) => emit(
    SurahMiniPlayerState(
      uiState: uiState,
      reciterId: 'imamsarr',
      surahNumber: surah,
      verseNumber: verse,
      playerState: playerState,
      position: position,
      duration: const Duration(minutes: 10),
      isSeekReady: true,
      listening: block == null
          ? null
          : ListeningStatus(
              reciterId: 'imamsarr',
              surahNumber: surah,
              isWaiting: true,
              block: block,
            ),
    ),
  );

  void end() => emit(const SurahMiniPlayerState());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final places = SurahPlaceRepository();
  late _Player player;
  late GlobalKey<NavigatorState> navigator;
  late List<bool> screen;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    locator.registerSingleton<BookmarkRepository>(_NoBookmarks());
    addTearDown(() => locator.unregister<BookmarkRepository>());
    player = _Player();
    addTearDown(player.close);
    navigator = GlobalKey();
    screen = [];
  });

  Future<void> settle(WidgetTester tester, [int seconds = 0]) async {
    // The surah is read in an isolate.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    final loading = find.byType(SurahDetailLoadingWidget);
    for (var i = 0; i < 100 && loading.evaluate().isNotEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(Duration(seconds: seconds));
    await tester.pump();
  }

  /// The home page is a button that opens the « Sourates » menu.
  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(400, 800),
    Locale locale = const Locale('fr'),
    ThemeData? theme,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi'
      '.toggle',
      (message) async {
        screen.add(_isEnable(message!));
        return const StandardMessageCodec().encodeMessage([null]);
      },
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => QuranSettingsCubit()),
          BlocProvider<AudioManagementCubit>(create: (_) => _IdleAudio()),
          BlocProvider<SurahMiniPlayerCubit>.value(value: player),
        ],
        child: MaterialApp(
          navigatorKey: navigator,
          theme: theme ?? const MaterialTheme().light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          onGenerateRoute: AppRoutes.onGenerateRoutes,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: ListView(
                children: [
                  TextButton(
                    onPressed: () => openSurahs(context),
                    child: const Text('menu'),
                  ),
                  const HomeActionsGrid(quizEntry: false),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.text('menu'));
    await settle(tester);
  }

  Future<void> openSurah(
    WidgetTester tester,
    int surah, {
    int? verse,
    bool fromList = false,
  }) async {
    navigator.currentState!.pushNamed(
      '/surah-detail',
      arguments: SurahDetailArguments(
        surahNumber: surah,
        initialAyahNumber: verse,
        fromSurahList: fromList,
      ),
    );
    await settle(tester);
  }

  Future<void> openVerse(WidgetTester tester, int verse) async {
    // In the bar, or in the header when nothing was scrolled yet.
    final icon = find.byTooltip('Aller au verset').hitTestable();
    await tester.tap(
      icon.evaluate().isEmpty ? find.textContaining('Aller à un verset') : icon,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField), '$verse');
    await tester.tap(find.text('Aller'));
    await settle(tester);
  }

  Finder card(int verse) => find.byWidgetPredicate(
    (widget) => widget is AyahCard && widget.verseNumber == verse,
  );

  /// How far the start of [verse] is from the top of the screen.
  double topOf(WidgetTester tester, int verse) =>
      tester.getTopLeft(card(verse)).dy;

  void expectAtTop(WidgetTester tester, int verse) {
    expect(card(verse), findsOneWidget);
    expect(topOf(tester, verse), inInclusiveRange(50, 160));
  }

  List<int> heard(WidgetTester tester) => [
    for (final card in tester.widgetList<AyahCard>(find.byType(AyahCard)))
      if (card.isHeard) card.verseNumber,
  ];

  Future<void> scrollBy(WidgetTester tester, double dy) async {
    await tester.drag(find.byType(CustomScrollView).last, Offset(0, -dy));
    await settle(tester);
  }

  group('« Sourates » menu', () {
    testWidgets('opens the list when nothing was read', (tester) async {
      await pumpApp(tester);
      await openMenu(tester);

      expect(find.byType(SurahListPage), findsOneWidget);
      expect(find.byType(SurahDetailPage), findsNothing);
    });

    testWidgets('opens the verse where the reading stopped', (tester) async {
      await places.save(const SurahPlace(15, 27));
      await pumpApp(tester);
      await openMenu(tester);

      expectAtTop(tester, 27);
      expect(find.text('Reprise au verset 27'), findsOneWidget);

      // Back to the list, then home.
      await navigator.currentState!.maybePop();
      await settle(tester, 4);
      expect(find.byType(SurahDetailPage), findsNothing);
      expect(find.byType(SurahListPage), findsOneWidget);
      await navigator.currentState!.maybePop();
      await settle(tester);
      expect(find.byType(SurahListPage), findsNothing);
      expect(find.text('menu'), findsOneWidget);
    });

    testWidgets('finds a verse far down the longest surah', (tester) async {
      await places.save(const SurahPlace(2, 255));
      await pumpApp(tester);
      await openMenu(tester);

      expectAtTop(tester, 255);
      await settle(tester, 12);
      expect(await places.read(), const SurahPlace(2, 255));
    });

    testWidgets('finds any verse of it from any other', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 2, verse: 8);
      var from = 8;
      for (final verse in [282, 255, 266, 5, 255, 281, 2, 266, 283, 100]) {
        await openVerse(tester, verse);
        expect(card(verse), findsOneWidget, reason: '$from to $verse');
        expect(
          topOf(tester, verse),
          inInclusiveRange(40, 160),
          reason: '$from to $verse',
        );
        from = verse;
      }
    });

    testWidgets('two quick touches open it once', (tester) async {
      await places.save(const SurahPlace(15, 27));
      await pumpApp(tester);
      final context = tester.element(find.text('menu'));
      openSurahs(context);
      openSurahs(context);
      await settle(tester);

      await navigator.currentState!.maybePop();
      await settle(tester, 4);
      expect(find.byType(SurahListPage), findsOneWidget);
      expect(find.byType(SurahDetailPage), findsNothing);
      await navigator.currentState!.maybePop();
      await settle(tester);
      expect(find.byType(SurahListPage), findsNothing);
      expect(find.text('menu'), findsOneWidget);
    });

    testWidgets('goes on from a surah chosen in the list', (tester) async {
      Future<void> tapTile() async {
        await tester.tap(find.byIcon(Icons.menu_book_rounded));
        await settle(tester);
      }

      await pumpApp(tester);
      await tapTile();
      await tester.tap(find.byType(SurahCard).at(1));
      await settle(tester);
      expect(find.byTooltip('Liste des sourates'), findsOneWidget);
      await scrollBy(tester, 900);
      await tester.pump(const Duration(seconds: 11));
      final place = (await places.read())!;
      expect(place.surah, 2);
      expect(place.ayah, greaterThan(1));

      await navigator.currentState!.maybePop();
      await settle(tester);
      await navigator.currentState!.maybePop();
      await settle(tester);
      await tapTile();
      expectAtTop(tester, place.ayah);
      expect(find.text('Reprise au verset ${place.ayah}'), findsOneWidget);
    });

    testWidgets('the list goes back home with the finger', (tester) async {
      await places.save(const SurahPlace(15, 27));
      await pumpApp(tester);
      await openMenu(tester);
      await navigator.currentState!.maybePop();
      await settle(tester, 4);

      final finger = await tester.startGesture(const Offset(3, 400));
      await finger.moveBy(const Offset(40, 0));
      await tester.pump(const Duration(milliseconds: 20));
      await finger.moveBy(const Offset(60, 0));
      await tester.pump(const Duration(milliseconds: 20));
      // It moves with the finger, over the home page.
      expect(find.byType(SurahListPage), findsOneWidget);
      expect(tester.getTopLeft(find.byType(SurahListPage)).dx, greaterThan(50));
      await finger.moveBy(const Offset(250, 0));
      await tester.pump(const Duration(milliseconds: 20));
      await finger.up();
      await settle(tester);
      expect(find.byType(SurahListPage), findsNothing);
      await openMenu(tester);
      expectAtTop(tester, 27);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('the button of the bar shows the list', (tester) async {
      await places.save(const SurahPlace(15, 27));
      await pumpApp(tester);
      await openMenu(tester);
      await tester.tap(find.byTooltip('Liste des sourates'));
      await settle(tester, 4);

      expect(find.byType(SurahDetailPage), findsNothing);
      expect(find.byType(SurahListPage), findsOneWidget);
    });
  });

  group('the place kept', () {
    testWidgets('is the verse read, after a while', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 15, verse: 40, fromList: true);
      await tester.pump(const Duration(seconds: 5));
      expect(await places.read(), isNull);
      await tester.pump(const Duration(seconds: 6));
      expect(await places.read(), const SurahPlace(15, 40));

      await scrollBy(tester, 900);
      await tester.pump(const Duration(seconds: 2));
      expect((await places.read())!.ayah, greaterThan(40));
    });

    testWidgets('stays when a surah is opened by mistake', (tester) async {
      await places.save(const SurahPlace(15, 27));
      await pumpApp(tester);
      await openSurah(tester, 36, fromList: true);
      await tester.pump(const Duration(seconds: 6));
      await navigator.currentState!.maybePop();
      await settle(tester, 20);

      expect(await places.read(), const SurahPlace(15, 27));
    });

    testWidgets('stays when a verse is opened from elsewhere', (tester) async {
      await places.save(const SurahPlace(15, 27));
      await pumpApp(tester);
      await openSurah(tester, 36, verse: 20);
      expect(find.byTooltip('Liste des sourates'), findsNothing);
      await tester.pump(const Duration(seconds: 30));

      expect(await places.read(), const SurahPlace(15, 27));
    });

    testWidgets('is cleared at the end of a surah', (tester) async {
      await places.save(const SurahPlace(15, 27));
      await pumpApp(tester);
      await openSurah(tester, 15, verse: 99, fromList: true);
      await tester.pump(const Duration(seconds: 5));
      expect(await places.read(), const SurahPlace(15, 27));
      await tester.pump(const Duration(seconds: 6));
      expect(await places.read(), isNull);

      await navigator.currentState!.maybePop();
      await settle(tester);
      expect(await places.read(), isNull);
    });

    testWidgets('waits while another page covers the surah', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 15, verse: 27, fromList: true);
      showDialog<void>(
        context: navigator.currentContext!,
        builder: (_) => const AlertDialog(content: Text('dialog')),
      );
      await tester.pump(const Duration(seconds: 25));
      expect(await places.read(), isNull);
      navigator.currentState!.pop();
      await tester.pump(const Duration(seconds: 11));
      await settle(tester);
      expect(await places.read(), const SurahPlace(15, 27));
    });

    testWidgets('waits while the app is put away', (tester) async {
      await places.save(const SurahPlace(15, 27));
      await pumpApp(tester);
      await openSurah(tester, 36, fromList: true);
      await tester.pump(const Duration(seconds: 3));
      final states = [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ];
      states.forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pump(const Duration(seconds: 30));
      expect(await places.read(), const SurahPlace(15, 27));

      states.reversed
          .skip(1)
          .followedBy([AppLifecycleState.resumed])
          .forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pump(const Duration(seconds: 11));
      await settle(tester);
      expect((await places.read())!.surah, 36);
    });

    testWidgets('and the page stay when a menu opens over it', (tester) async {
      await pumpApp(tester, size: const Size(360, 640));
      await openSurah(tester, 2, fromList: true);
      await settle(tester, 12);
      await tester.tap(find.byTooltip('Affichage et réglages'));
      await settle(tester);
      await navigator.currentState!.maybePop();
      await settle(tester);
      await openVerse(tester, 282);
      // In the middle of a long verse.
      await scrollBy(tester, 400);
      await settle(tester, 2);
      final before = topOf(tester, 282);
      expect(before, lessThan(-200));
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip('Affichage et réglages'));
        await settle(tester);
        expect(topOf(tester, 282), before);
        await navigator.currentState!.maybePop();
        await settle(tester);
        expect(topOf(tester, 282), before);
      }
      expect(await places.read(), const SurahPlace(2, 282));
    });

    testWidgets('comes back in another display or translation', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 15, verse: 40, fromList: true);
      await settle(tester, 12);
      await scrollBy(tester, 900);
      await settle(tester, 2);
      final place = (await places.read())!;
      expect(place.ayah, greaterThan(40));

      await tester.tap(find.byTooltip('Affichage et réglages'));
      await settle(tester);
      await tester.tap(find.text('Arabe Seulement'));
      await settle(tester, 2);
      expectAtTop(tester, place.ayah);
      expect(await places.read(), place);

      tester
          .element(find.byType(SurahDetailContent))
          .read<SurahDetailCubit>()
          .loadSurah(15);
      await settle(tester, 2);
      expectAtTop(tester, place.ayah);
      expect(await places.read(), place);
    });

    testWidgets('is cleared once a long last verse is heard', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 73, fromList: true);
      player.hear(73, 1);
      await settle(tester, 12);
      player.hear(73, 20, position: const Duration(minutes: 9));
      await settle(tester, 2);
      expect(await places.read(), const SurahPlace(73, 20));

      // Closed in the middle of it, then heard to its end.
      player.hear(73, 20);
      player.end();
      await settle(tester, 2);
      expect(await places.read(), const SurahPlace(73, 20));
      player.hear(73, 20, position: const Duration(minutes: 9, seconds: 59));
      await settle(tester);
      player.end();
      await settle(tester, 2);
      expect(await places.read(), isNull);
    });

    test('only a verse of the Quran is read back', () async {
      for (final value in ['0:1', '115:1', '15:0', '15:100', '15', 'a:b', '']) {
        SharedPreferences.setMockInitialValues({
          SurahPlaceRepository.placeKey: value,
        });
        expect(await places.read(), isNull, reason: value);
      }
      SharedPreferences.setMockInitialValues({
        SurahPlaceRepository.placeKey: '15:99',
      });
      expect(await places.read(), const SurahPlace(15, 99));
    });
  });

  group('the verse being heard', () {
    final follow = find.byTooltip('Suivre la lecture');
    final stop = find.byTooltip('Arrêter le suivi');

    testWidgets('comes on screen and stands out', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 15);
      expect(find.byType(VerseFollowButton), findsNothing);
      expect(heard(tester), isEmpty);

      player.hear(15, 1);
      await settle(tester);
      expect(heard(tester), [1]);
      expect(stop, findsOneWidget);
      for (final verse in [2, 3, 4, 5, 6]) {
        player.hear(15, verse);
        await settle(tester);
        expect(heard(tester), [verse]);
        expectAtTop(tester, verse);
      }

      // The player goes on to the next surah.
      player.hear(16, 1);
      await settle(tester);
      expect(heard(tester), isEmpty);
      expect(stop, findsNothing);
      expectAtTop(tester, 6);
    });

    testWidgets('is reached after a verse longer than the screen', (
      tester,
    ) async {
      await pumpApp(tester, size: const Size(360, 640));
      await openSurah(tester, 2);
      player.hear(2, 282);
      await settle(tester);
      expect(tester.getSize(card(282)).height, greaterThan(640));
      expect(topOf(tester, 282), inInclusiveRange(40, 120));

      // Scrolled by hand to be read to its end.
      await scrollBy(tester, 300);
      expect(stop, findsOneWidget);
      // It stays there when the app or the page comes back.
      final before = topOf(tester, 282);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(topOf(tester, 282), before);
      await tester.tap(find.byTooltip('Affichage et réglages'));
      await settle(tester);
      await navigator.currentState!.maybePop();
      await settle(tester);
      expect(topOf(tester, 282), before);

      player.hear(2, 283);
      await settle(tester);
      expectAtTop(tester, 283);
    });

    testWidgets('is reached even when the phone misses the frames', (
      tester,
    ) async {
      await pumpApp(tester, size: const Size(360, 640));
      await openSurah(tester, 2);
      player.hear(2, 282);
      await settle(tester);
      player.hear(2, 283);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expectAtTop(tester, 283);
    });

    testWidgets('is followed when the sound starts again', (tester) async {
      player.hear(15, 27, playerState: AudioPlayerState.paused);
      await pumpApp(tester);
      await openSurah(tester, 15);
      expect(follow, findsOneWidget);
      player.hear(15, 27);
      await settle(tester);
      expect(stop, findsOneWidget);
      expectAtTop(tester, 27);

      // Not when that was stopped here.
      await tester.tap(stop);
      player.hear(15, 28, playerState: AudioPlayerState.paused);
      await settle(tester);
      player.hear(15, 28);
      await settle(tester);
      expect(follow, findsOneWidget);
      expectAtTop(tester, 27);
    });

    testWidgets('leaves the page when the player comes to its surah', (
      tester,
    ) async {
      player.hear(14, 52);
      await pumpApp(tester);
      await openSurah(tester, 15, verse: 40);
      player.hear(15, 1);
      await settle(tester);
      expectAtTop(tester, 40);
      player.hear(15, 1, playerState: AudioPlayerState.paused);
      player.hear(15, 2);
      await settle(tester);
      expectAtTop(tester, 40);
      expect(follow, findsOneWidget);
    });

    testWidgets('is seen above the open player to the last one', (
      tester,
    ) async {
      await pumpApp(tester);
      await openSurah(tester, 15);
      player.hear(15, 99);
      await settle(tester);
      // Behind the panel, once it is open.
      expect(tester.getBottomLeft(card(99)).dy, greaterThan(600));
      player.hear(15, 99, uiState: SurahMiniPlayerUiState.expanded);
      await settle(tester);
      expectAtTop(tester, 99);
    });

    testWidgets('is left alone after a scroll by hand', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 15);
      player.hear(15, 20);
      await settle(tester);
      expectAtTop(tester, 20);

      expect(screen.last, isTrue);
      await scrollBy(tester, -600);
      expect(follow, findsOneWidget);
      expect(screen.last, isFalse);
      final verse = tester
          .widget<AyahCard>(find.byType(AyahCard).at(1))
          .verseNumber;
      final before = topOf(tester, verse);
      player.hear(15, 21);
      await settle(tester);
      expect(topOf(tester, verse), before);

      await tester.tap(follow);
      await settle(tester);
      expect(screen.last, isTrue);
      expectAtTop(tester, 21);
      player.hear(15, 22);
      await settle(tester);
      expectAtTop(tester, 22);
    });

    testWidgets('can be asked for during a fling', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 15);
      player.hear(15, 20);
      await settle(tester);
      await tester.fling(
        find.byType(CustomScrollView).last,
        const Offset(0, 300),
        3000,
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(follow);
      await settle(tester);

      expect(stop, findsOneWidget);
      expectAtTop(tester, 20);
    });

    testWidgets('stops being followed with the button', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 15);
      player.hear(15, 20);
      await settle(tester);
      await tester.tap(stop);
      await settle(tester);
      player.hear(15, 25);
      await settle(tester);
      expectAtTop(tester, 20);

      // Listening again is a new start.
      player.end();
      await settle(tester);
      expect(follow, findsNothing);
      player.hear(15, 3);
      await settle(tester);
      expectAtTop(tester, 3);
    });

    testWidgets('is where its surah opens', (tester) async {
      await places.save(const SurahPlace(15, 27));
      player.hear(15, 60);
      await pumpApp(tester);
      await openMenu(tester);

      expectAtTop(tester, 60);
      expect(find.text('Reprise au verset 27'), findsNothing);
      expect(stop, findsOneWidget);
    });

    testWidgets('does not replace a verse that was asked for', (tester) async {
      player.hear(15, 60);
      await pumpApp(tester);
      await openSurah(tester, 15, verse: 10);
      expectAtTop(tester, 10);
      player.hear(15, 61);
      await settle(tester);
      expectAtTop(tester, 10);
      expect(follow, findsOneWidget);
    });

    testWidgets('is caught up when the page comes back', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 15);
      player.hear(15, 5);
      await settle(tester);
      navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold()),
      );
      await settle(tester);
      for (var verse = 6; verse <= 50; verse++) {
        player.hear(15, verse);
        await tester.pump(const Duration(milliseconds: 50));
      }
      navigator.currentState!.pop();
      await settle(tester);

      expectAtTop(tester, 50);
    });

    testWidgets('is where the place is kept', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 15, fromList: true);
      player.hear(15, 1);
      await settle(tester, 12);
      player.hear(15, 30);
      await settle(tester, 2);

      expect(await places.read(), const SurahPlace(15, 30));
    });

    testWidgets('stays on screen in another display', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 15);
      player.hear(15, 40);
      await settle(tester);
      await tester.tap(find.byTooltip('Affichage et réglages'));
      await settle(tester);
      expect(find.text('Paramètres du Coran'), findsOneWidget);
      await tester.tap(find.text('Arabe Seulement'));
      await settle(tester);

      expect(
        tester.widget<AyahCard>(card(40)).displayMode,
        AyahDisplayMode.arabicOnly,
      );
      expectAtTop(tester, 40);
    });

    testWidgets('keeps the screen on while it is followed', (tester) async {
      await pumpApp(tester);
      await openSurah(tester, 15);
      expect(screen, isEmpty);
      player.hear(15, 5);
      await settle(tester);
      expect(screen.last, isTrue);
      player.hear(15, 5, playerState: AudioPlayerState.paused);
      await settle(tester);
      expect(screen.last, isFalse);
      player.hear(15, 5);
      await settle(tester);
      expect(screen.last, isTrue);
      // A verse that does not come, without a connection.
      player.hear(
        15,
        6,
        playerState: AudioPlayerState.loading,
        block: FetchBlock.offline,
      );
      await settle(tester);
      expect(screen.last, isFalse);
      player.hear(15, 6);
      await settle(tester);
      expect(screen.last, isTrue);
      await navigator.currentState!.maybePop();
      await settle(tester);
      expect(screen.last, isFalse);
    });
  });

  for (final (name, locale, theme) in [
    ('light', const Locale('fr'), const MaterialTheme().light()),
    ('dark, in Arabic', const Locale('ar'), const MaterialTheme().dark()),
  ]) {
    testWidgets('everything fits a small phone, $name', (tester) async {
      await places.save(const SurahPlace(63, 5));
      await pumpApp(
        tester,
        size: const Size(320, 568),
        locale: locale,
        theme: theme,
        textScale: 1.6,
      );
      await openMenu(tester);
      player.hear(63, 6);
      await settle(tester);
      await scrollBy(tester, -300);
      expect(tester.takeException(), isNull);
      expect(find.byType(VerseFollowButton), findsOneWidget);
      final button = tester.getRect(find.byType(VerseFollowButton));
      expect(button.left, greaterThanOrEqualTo(0));
      expect(button.right, lessThanOrEqualTo(320));
      // Small, on the line of the player and not over it.
      final pill = tester.getRect(find.byType(PlayerPlayButton));
      final name = tester.getRect(find.byType(PlayerArabicName));
      expect(button.size, const Size.square(48));
      expect(button.center.dy, moreOrLessEquals(pill.center.dy, epsilon: 1));
      expect(button.overlaps(name), isFalse);
    });
  }
}

/// The switch is the last value of the message of the plugin.
bool _isEnable(ByteData message) =>
    message.getUint8(message.lengthInBytes - 1) == 1;
