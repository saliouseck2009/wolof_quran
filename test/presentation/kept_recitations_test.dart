import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/core/services/shared_videos.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/repositories/kept_recitations_repository.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/widgets/listening/kept_recitations_prompt.dart';
import 'package:wolof_quran/presentation/widgets/settings/kept_recitations_settings_item.dart';
import 'package:wolof_quran/service_locator.dart';

class _Kept implements KeptRecitationsRepository {
  @override
  bool? keepsListened;

  @override
  Future<void> setKeepsListened(bool keeps) async => keepsListened = keeps;
}

PlayingAudioInfo _playing(String reciterId) =>
    PlayingAudioInfo(surahNumber: 112, ayahNumber: 1, reciterId: reciterId);

void main() {
  late _Kept kept;
  late StreamController<PlayingAudioInfo?> player;
  const title = 'Garder les sourates que vous écoutez ?';

  setUp(() {
    kept = _Kept();
    player = StreamController.broadcast();
    locator.registerSingleton<KeptRecitationsRepository>(kept);
  });
  tearDown(() {
    player.close();
    return locator.unregister<KeptRecitationsRepository>();
  });

  Future<void> pump(
    WidgetTester tester, {
    Widget home = const Scaffold(),
    double textScale = 1,
  }) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      KeptRecitationsPrompt(
        playing: player.stream,
        repository: kept,
        navigatorKey: navigatorKey,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> hear(WidgetTester tester, String reciterId) async {
    player.add(_playing(reciterId));
    await tester.pumpAndSettle();
  }

  testWidgets('asked once, with the first recitation of Quran Foundation', (
    tester,
  ) async {
    await pump(tester);
    await hear(tester, imamSarrId);
    expect(find.text(title), findsNothing);

    await hear(tester, 'husary');
    expect(find.text(title), findsOneWidget);
    // The next verse does not open a second one.
    await hear(tester, 'husary');
    expect(find.text(title), findsOneWidget);

    await tester.tap(find.text('Garder'));
    await tester.pumpAndSettle();
    expect(kept.keepsListened, isTrue);
    await hear(tester, 'husary');
    expect(find.text(title), findsNothing);
  });

  testWidgets('the yes stands out, the no stays as large', (tester) async {
    await pump(tester);
    await hear(tester, 'husary');
    final yes = find.widgetWithText(FilledButton, 'Garder');
    final no = find.widgetWithText(OutlinedButton, 'Non, merci');
    expect(yes, findsOneWidget);
    expect(no, findsOneWidget);
    expect(tester.getSize(no), tester.getSize(yes));
  });

  testWidgets('no, or no answer, keeps nothing and is not asked again', (
    tester,
  ) async {
    for (final close in [
      () => tester.tap(find.text('Non, merci')),
      () => tester.tapAt(const Offset(20, 20)),
    ]) {
      kept.keepsListened = null;
      await pump(tester);
      await hear(tester, 'husary');
      await close();
      await tester.pumpAndSettle();
      expect(kept.keepsListened, isFalse);
      await hear(tester, 'husary');
      expect(find.text(title), findsNothing);
    }
  });

  testWidgets('waits for the app to be on the screen', (tester) async {
    await pump(tester);
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    player.add(_playing('husary'));
    await tester.pump();
    expect(kept.keepsListened, isNull);
    for (final state in const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, textScale: 1.5);
    await hear(tester, 'husary');
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Non, merci'));
    await tester.tap(find.text('Non, merci'));
    await tester.pumpAndSettle();
    expect(kept.keepsListened, isFalse);
  });

  testWidgets('the settings change the answer, once it was given', (
    tester,
  ) async {
    expect(KeptRecitationsSettingsItem.isAvailable, isFalse);
    kept.keepsListened = false;
    expect(KeptRecitationsSettingsItem.isAvailable, isTrue);
    await pump(
      tester,
      home: const Scaffold(body: KeptRecitationsSettingsItem()),
    );
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.tap(find.text('Garder les récitations écoutées'));
    await tester.pumpAndSettle();
    expect(kept.keepsListened, isTrue);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  test('no copy stays of the videos that were shared', () async {
    final root = Directory.systemTemp.createTempSync('shared_videos');
    addTearDown(() => root.deleteSync(recursive: true));
    File put(String name) =>
        File(p.join(root.path, name))..createSync(recursive: true);
    final videos = [
      put('chapter_2_verse_255_17.mp4'),
      put('share_plus/chapter_2_verses_1_5_18.mp4'),
    ];
    final other = put('joined_audio/husary/a.mp3');

    // The app that receives them may still be reading.
    await SharedVideos.clear(root);
    expect([for (final file in videos) file.existsSync()], [true, true]);

    final later = DateTime.now().add(const Duration(hours: 2));
    await SharedVideos.clear(root, now: () => later);
    expect([for (final file in videos) file.existsSync()], [false, false]);
    expect(other.existsSync(), isTrue);
    await SharedVideos.clear(Directory(p.join(root.path, 'nowhere')));
  });
}
