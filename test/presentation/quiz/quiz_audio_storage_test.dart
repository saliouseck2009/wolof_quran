import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_audio_storage.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_audio_storage_repository.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_audio_storage_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_settings_page.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

class FakeAudioStorage implements QuizAudioStorageRepository {
  QuizAudioStorageState value = const QuizAudioStorageState(
    usedBytes: 13100000,
    lots: [
      QuizAudioLot(
        level: 'facile',
        verseCount: 216,
        cachedVerses: 216,
        totalBytes: 9400000,
        cachedBytes: 9400000,
      ),
      QuizAudioLot(
        level: 'moyen',
        verseCount: 190,
        cachedVerses: 0,
        totalBytes: 9900000,
        cachedBytes: 0,
      ),
      QuizAudioLot(
        level: 'difficile',
        verseCount: 176,
        cachedVerses: 80,
        totalBytes: 9200000,
        cachedBytes: 3700000,
        pending: true,
        waitingWifi: true,
      ),
    ],
  );
  final wifiCalls = <bool>[];
  var removedListened = 0;
  var cleared = 0;

  @override
  Future<QuizAudioStorageState> state() async => value;

  @override
  Future<void> setWifiOnly(bool wifiOnly) async => wifiCalls.add(wifiOnly);

  @override
  Future<int> removeListenedVerses() async => ++removedListened;

  @override
  Future<void> clear() async {
    cleared++;
    value = QuizAudioStorageState(
      usedBytes: 0,
      lots: [
        for (final lot in value.lots)
          QuizAudioLot(
            level: lot.level,
            verseCount: lot.verseCount,
            cachedVerses: 0,
            totalBytes: lot.totalBytes,
            cachedBytes: 0,
          ),
      ],
    );
  }
}

void main() {
  late QuizGameHarness h;
  late FakeAudioStorage storage;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.runAsync(() async => h = await QuizGameHarness.create());
    addTearDown(() => tester.runAsync(h.dispose));
    storage = FakeAudioStorage();
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: QuizSettingsPage(
          services: h.services,
          audioStorage: (_) async => storage,
        ),
      ),
    );
    await pumpUntilFound(tester, find.text('Réglages du quiz'));
  }

  testWidgets('FunReglages: « Récitation » with Basfar and « Gérer »', (
    tester,
  ) async {
    await openSettings(tester);

    expect(find.text('RÉCITATION (DEVINE LA SOURATE)'), findsOneWidget);
    expect(
      find.text("Abdallah Basfar · d'autres récitateurs bientôt"),
      findsOneWidget,
    );
    expect(find.text('Changer'), findsOneWidget, reason: 'the moment only');
    expect(find.text('Sons'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('setting-offline')));
    await pumpUntilFound(tester, find.text('13,1 Mo sur ce téléphone'));
    expect(find.text('DEVINE LA SOURATE'), findsOneWidget);
    expect(find.text('216 versets'), findsOneWidget);
    expect(find.text('9,4 Mo'), findsOneWidget);
    expect(
      find.text('190 versets · arrive quand tu joues ce niveau'),
      findsOneWidget,
    );
    expect(find.text('0,0 / 9,9 Mo'), findsOneWidget);
    expect(find.text('176 versets · attend le Wi-Fi'), findsOneWidget);
    expect(find.text('3,7 / 9,2 Mo'), findsOneWidget);
  });

  testWidgets('FunAudioStockage: options saved, cache cleared after '
      'confirmation', (tester) async {
    await openSettings(tester);
    await tester.tap(find.byKey(const ValueKey('setting-offline')));
    await pumpUntilFound(tester, find.text('OPTIONS'));

    Finder switchOf(String key) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(Switch),
    );
    expect(tester.widget<Switch>(switchOf('storage-wifi')).value, isTrue);
    await tester.tap(switchOf('storage-wifi'));
    await settle(tester);
    expect(h.settings.value.audioWifiOnly, isFalse);
    expect(storage.wifiCalls, [false]);

    await tester.ensureVisible(switchOf('storage-keep'));
    await tester.tap(switchOf('storage-keep'));
    await settle(tester);
    expect(h.settings.value.keepListenedVerses, isFalse);
    expect(storage.removedListened, 1);

    final clear = find.byKey(const ValueKey('storage-clear'));
    await tester.ensureVisible(clear);
    await tester.pumpAndSettle();
    await tester.tap(clear);
    await pumpUntilFound(tester, find.text('Vider le cache audio ?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Garder les récitations'));
    await settle(tester);
    expect(storage.cleared, 0);

    await tester.ensureVisible(clear);
    await tester.pumpAndSettle();
    await tester.tap(clear);
    await pumpUntilFound(
      tester,
      find.byKey(const ValueKey('storage-clear-confirm')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('storage-clear-confirm')));
    await settle(tester);
    expect(storage.cleared, 1);
    await settle(tester);
    expect(find.text('Vider le cache audio (0,0 Mo)'), findsOneWidget);
  });

  testWidgets('recette D3: FunReglages and FunAudioStockage fit 320 wide '
      'with a doubled font', (tester) async {
    await tester.runAsync(() async => h = await QuizGameHarness.create());
    addTearDown(() => tester.runAsync(h.dispose));
    storage = FakeAudioStorage();
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(2),
        ),
        child: MaterialApp(
          home: QuizSettingsPage(
            services: h.services,
            audioStorage: (_) async => storage,
          ),
        ),
      ),
    );
    final offline = find.byKey(const ValueKey('setting-offline'));
    await pumpUntilFound(tester, find.text('Réglages du quiz'));
    await tester.scrollUntilVisible(
      offline,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(offline);
    await tester.pumpAndSettle();
    await tester.tap(offline);
    await pumpUntilFound(tester, find.text('13,1 Mo sur ce téléphone'));
    final clear = find.byKey(const ValueKey('storage-clear'));
    await tester.scrollUntilVisible(
      clear,
      200,
      scrollable: find
          .descendant(
            of: find.byType(QuizAudioStoragePage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(clear);
    await tester.pumpAndSettle();
    await tester.tap(clear);
    await pumpUntilFound(tester, find.text('Vider le cache audio ?'));
    await tester.pumpAndSettle();
    // Overflows are reported by the framework and fail the test.
  });
}
