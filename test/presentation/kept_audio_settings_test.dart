import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/repositories/audio_cache_repository.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/widgets/settings/kept_audio_settings_item.dart';
import 'package:wolof_quran/service_locator.dart';

class _FakeCache implements AudioCacheRepository {
  int bytes = 212 * 1000 * 1000;

  /// What is being heard.
  int inUse = 0;

  @override
  int limitMegabytes = 300;

  @override
  Future<void> setLimitMegabytes(int megabytes) async =>
      limitMegabytes = megabytes;

  @override
  Future<int> usedBytes() async => bytes;

  @override
  Future<void> clear() async => bytes = inUse;
}

void main() {
  late _FakeCache cache;

  setUp(() {
    cache = _FakeCache();
    locator.registerSingleton<AudioCacheRepository>(cache);
  });
  tearDown(() => locator.unregister<AudioCacheRepository>());

  Future<void> pump(WidgetTester tester, {String language = 'fr'}) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: SingleChildScrollView(child: KeptAudioSettingsItem()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tells the room taken, changes the size and empties it', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('212 Mo sur 300 Mo'), findsOneWidget);
    await tester.tap(find.byType(KeptAudioSettingsItem));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 Go'));
    await tester.pumpAndSettle();
    expect(cache.limitMegabytes, 1000);
    await tester.tap(find.text('Vider (212 Mo)'));
    await tester.pumpAndSettle();
    expect(find.text('Rien à vider'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('0 Mo sur 1 Go'), findsOneWidget);
  });

  testWidgets('says that what is heard is kept', (tester) async {
    cache.inUse = 12 * 1000 * 1000;
    await pump(tester);
    await tester.tap(find.byType(KeptAudioSettingsItem));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vider (212 Mo)'));
    await tester.pumpAndSettle();
    expect(find.text("L'audio en cours d'écoute est gardé."), findsOneWidget);
    expect(find.text('Vider (12 Mo)'), findsOneWidget);
  });

  for (final language in ['fr', 'en', 'ar']) {
    testWidgets('fits a small phone with large text, in $language', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 640)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, language: language);
      await tester.tap(find.byType(KeptAudioSettingsItem));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
