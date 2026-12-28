import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/core/config/theme/seasonal_theme.dart';
import 'package:wolof_quran/core/config/theme/theme.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/widgets/daily_inspiration_share_modal.dart';

const _translation = quran.Translation.frHamidullah;

String _arabic(int surah, int verse) =>
    quran.getVerse(surah, verse, verseEndSymbol: false);

String _french(int surah, int verse) =>
    quran.getVerseTranslation(surah, verse, translation: _translation);

void main() {
  Future<void> pumpSheet(
    WidgetTester tester, {
    required int surah,
    required int verse,
    Size size = const Size(390, 844),
    ThemeData? theme,
    Locale locale = const Locale('fr'),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: DailyInspirationShareModal(
            verseNumber: verse,
            arabicText: surah == 0 ? 'نص' : _arabic(surah, verse),
            translation: surah == 0 ? 'Sans sourate' : _french(surah, verse),
            translationSource: 'Hamidullah',
            surahName: surah == 0 ? '' : quran.getSurahName(surah),
            surahNumber: surah,
            translationId: _translation,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> openTool(WidgetTester tester, String tool) async {
    final tray = find.byKey(ValueKey('share-tray-$tool'));
    if (tray.evaluate().isNotEmpty) return;
    await tester.tap(find.byKey(ValueKey('share-tool-$tool')));
    await tester.pumpAndSettle();
  }

  Finder card(int verse) => find.byKey(ValueKey('share-range-verse-$verse'));

  Future<void> tapVerse(WidgetTester tester, int verse) async {
    await openTool(tester, 'verses');
    await tester.ensureVisible(card(verse));
    await tester.pumpAndSettle();
    await tester.tap(card(verse));
    await tester.pumpAndSettle();
  }

  /// Back to the large card.
  Future<void> done(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('share-range-done')));
    await tester.pumpAndSettle();
  }

  String summary(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const ValueKey('share-range-summary')))
      .textSpan!
      .toPlainText();

  testWidgets('opens on the single verse it was asked for', (tester) async {
    await pumpSheet(tester, surah: 1, verse: 2);

    expect(find.text('Versets'), findsOneWidget);
    expect(find.text('Verset 2'), findsOneWidget);
    expect(find.text(_french(1, 2)), findsOneWidget);
    expect(find.byKey(const ValueKey('share-preview-next')), findsNothing);

    await openTool(tester, 'verses');
    expect(find.text('Choisir les versets'), findsOneWidget);
    expect(summary(tester), 'Verset 2  1 verset');
    expect(find.text('Touchez un autre verset pour l’ajouter.'), findsOne);

    await done(tester);
    expect(find.text('Verset 2'), findsOneWidget);
  });

  testWidgets('a touched verse is added, with those in between', (
    tester,
  ) async {
    await pumpSheet(tester, surah: 1, verse: 2);
    await tapVerse(tester, 3);
    expect(summary(tester), 'Versets 2–3  2 versets');
    expect(find.text('Image · verset 3'), findsOneWidget);
    expect(find.text('Touchez une extrémité pour l’enlever.'), findsOne);

    // Verse 2 comes too, being between those touched.
    await tester.pumpWidget(const SizedBox());
    await pumpSheet(tester, surah: 1, verse: 1);
    await tapVerse(tester, 3);
    await tapVerse(tester, 4);
    expect(summary(tester), 'Versets 1–4  4 versets');
    expect(find.bySemanticsLabel('Versets 1–4'), findsOneWidget);

    await done(tester);
    expect(find.text('1–4'), findsOneWidget);
    expect(find.text('4 / 4'), findsOneWidget);
    expect(find.text(_french(1, 4)), findsOneWidget);
    expect(find.text(_arabic(1, 4)), findsOneWidget);
    expect(find.textContaining('· 1:4'), findsOneWidget);
  });

  testWidgets('a touched end is removed, but never the last verse', (
    tester,
  ) async {
    await pumpSheet(tester, surah: 1, verse: 2);
    await tapVerse(tester, 3);
    await tapVerse(tester, 2);
    expect(summary(tester), 'Verset 3  1 verset');
    await tapVerse(tester, 3);
    expect(summary(tester), 'Verset 3  1 verset');
    expect(find.text('Image'), findsOneWidget);
  });

  testWidgets('a verse in the middle becomes the one of the image', (
    tester,
  ) async {
    await pumpSheet(tester, surah: 1, verse: 1);
    await tapVerse(tester, 2);
    await tapVerse(tester, 3);
    await tapVerse(tester, 2);
    expect(summary(tester), 'Versets 1–3  3 versets');
    expect(find.text('Image · verset 2'), findsOneWidget);
  });

  testWidgets('the handles move the ends', (tester) async {
    await pumpSheet(tester, surah: 1, verse: 1);
    await openTool(tester, 'verses');
    final last = find.byKey(const ValueKey('share-range-last'));
    final pitch = tester.getCenter(card(2)).dx - tester.getCenter(card(1)).dx;

    await tester.timedDrag(
      last,
      Offset(pitch, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();
    expect(summary(tester), 'Versets 1–2  2 versets');

    await tester.timedDrag(
      find.byKey(const ValueKey('share-range-first')),
      Offset(pitch, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();
    expect(summary(tester), 'Verset 2  1 verset');
  });

  testWidgets('the first handle is out of the back gesture of Android', (
    tester,
  ) async {
    await pumpSheet(tester, surah: 1, verse: 1);
    await openTool(tester, 'verses');
    expect(
      tester.getCenter(find.byKey(const ValueKey('share-range-first'))).dx,
      greaterThanOrEqualTo(36),
    );
  });

  testWidgets('a handle held at the edge brings the next verses', (
    tester,
  ) async {
    await pumpSheet(tester, surah: 1, verse: 1);
    await openTool(tester, 'verses');
    final last = find.byKey(const ValueKey('share-range-last'));
    final gesture = await tester.startGesture(tester.getCenter(last));
    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveTo(Offset(380, tester.getCenter(last).dy));
    await tester.pump();
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(summary(tester), 'Versets 1–7  7 versets');
    expect(tester.takeException(), isNull);
  });

  testWidgets('in Arabic the cards and the handles go the other way', (
    tester,
  ) async {
    await pumpSheet(tester, surah: 1, verse: 1, locale: const Locale('ar'));
    await openTool(tester, 'verses');
    expect(
      tester.getCenter(card(2)).dx,
      lessThan(tester.getCenter(card(1)).dx),
    );
    final pitch = tester.getCenter(card(2)).dx - tester.getCenter(card(1)).dx;
    await tester.timedDrag(
      find.byKey(const ValueKey('share-range-last')),
      Offset(pitch, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();
    expect(summary(tester), startsWith('الآيات 1–2'));
  });

  testWidgets('a French translation reads from the left in the Arabic app', (
    tester,
  ) async {
    await pumpSheet(tester, surah: 1, verse: 2, locale: const Locale('ar'));
    await openTool(tester, 'verses');
    final texts = tester.widgetList<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText && widget.text.toPlainText() == _french(1, 2),
      ),
    );
    // The large card behind, and the small one.
    expect(texts, hasLength(2));
    expect(texts.map((text) => text.textDirection).toSet(), {
      TextDirection.ltr,
    });
  });

  testWidgets('the whole surah in one touch, when it fits in a video', (
    tester,
  ) async {
    await pumpSheet(tester, surah: 1, verse: 2);
    await openTool(tester, 'verses');
    await tester.tap(find.text('Toute la sourate'));
    await tester.pumpAndSettle();
    expect(summary(tester), 'Versets 1–7  7 versets');

    await pumpSheet(tester, surah: 2, verse: 2);
    await tester.pumpAndSettle();
    expect(find.text('Toute la sourate'), findsNothing);
  });

  testWidgets('the pager stops at both ends of the range', (tester) async {
    await pumpSheet(tester, surah: 1, verse: 2);
    await tapVerse(tester, 3);
    await done(tester);

    IconButton button(String key) =>
        tester.widget<IconButton>(find.byKey(ValueKey(key)));

    expect(button('share-preview-previous').onPressed, isNotNull);
    expect(button('share-preview-next').onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('share-preview-previous')));
    await tester.pumpAndSettle();

    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('Verset 2'), findsOneWidget);
    expect(button('share-preview-previous').onPressed, isNull);
    expect(button('share-preview-next').onPressed, isNotNull);
  });

  testWidgets('a range never holds more than twenty verses', (tester) async {
    await pumpSheet(tester, surah: 2, verse: 1);
    await openTool(tester, 'verses');
    // Above the handles, which are half-way down.
    final top = tester.getTopLeft(card(1)).dy;
    Future<void> scrollTo(int verse) async {
      for (var i = 0; i < 40 && card(verse).evaluate().isEmpty; i++) {
        await tester.dragFrom(Offset(195, top + 30), const Offset(-150, 0));
        await tester.pump();
      }
    }

    await scrollTo(20);
    await tapVerse(tester, 20);
    expect(summary(tester), 'Versets 1–20  20 versets');

    // One more would be too many: it starts again from there.
    await scrollTo(21);
    await tapVerse(tester, 21);
    expect(summary(tester), 'Verset 21  1 verset');
  });

  testWidgets('the picker fits small screens and large texts', (tester) async {
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final (size, scale) in const [
      (Size(320, 568), 1.0),
      (Size(320, 568), 1.6),
      (Size(844, 390), 1.0),
      (Size(1024, 1366), 1.0),
    ]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpWidget(const SizedBox());
      await pumpSheet(tester, surah: 2, verse: 282, size: size);
      await openTool(tester, 'verses');
      expect(tester.takeException(), isNull, reason: '$size $scale');
      expect(card(282), findsOneWidget, reason: '$size $scale');
    }
  });

  testWidgets('no range to pick without a real surah', (tester) async {
    await pumpSheet(tester, surah: 0, verse: 0);

    expect(find.text('Versets'), findsNothing);
    expect(find.byKey(const ValueKey('share-tool-verses')), findsNothing);
    expect(find.text('Sans sourate'), findsOneWidget);
  });

  testWidgets('the share buttons are in reach as soon as the sheet opens', (
    tester,
  ) async {
    await pumpSheet(tester, surah: 1, verse: 2);

    final sheet = tester.getRect(find.byType(DailyInspirationShareModal));
    for (final label in ['Image', 'Vidéo']) {
      final button = tester.getRect(find.text(label));
      expect(sheet.contains(button.topLeft), isTrue, reason: label);
      expect(sheet.contains(button.bottomRight), isTrue, reason: label);
    }
    expect(find.byType(Scrollable), findsNothing);
  });

  testWidgets('opens below the status bar of the phone', (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 62, bottom: 34);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDailyInspirationShareModal(
              context,
              1,
              _arabic(112, 1),
              _french(112, 1),
              'Hamidullah',
              quran.getSurahName(112),
              112,
              translationId: _translation,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final sheet = tester.getRect(find.byType(DailyInspirationShareModal));
    expect(sheet.top, greaterThanOrEqualTo(62));
    expect(sheet.bottom, 874);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tool opens its options and closes them again', (tester) async {
    await pumpSheet(tester, surah: 1, verse: 2);
    expect(find.byKey(const ValueKey('share-tray-text')), findsNothing);

    await openTool(tester, 'text');
    expect(find.byKey(const ValueKey('share-tray-text')), findsOneWidget);

    // Another tool takes its place.
    await openTool(tester, 'background');
    expect(find.byKey(const ValueKey('share-tray-text')), findsNothing);
    expect(find.byKey(const ValueKey('share-tray-background')), findsOneWidget);

    // The same tool again closes it.
    await tester.tap(find.byKey(const ValueKey('share-tool-background')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('share-tray-background')), findsNothing);
  });

  testWidgets('the text tool picks what the card shows', (tester) async {
    await pumpSheet(tester, surah: 1, verse: 2);
    expect(find.text(_arabic(1, 2)), findsOneWidget);
    expect(find.text(_french(1, 2)), findsOneWidget);

    await openTool(tester, 'text');
    await tester.tap(find.byKey(const ValueKey('share-mode-arabicOnly')));
    await tester.pumpAndSettle();
    expect(find.text(_arabic(1, 2)), findsOneWidget);
    expect(find.text(_french(1, 2)), findsNothing);

    await tester.tap(find.byKey(const ValueKey('share-mode-translationOnly')));
    await tester.pumpAndSettle();
    expect(find.text(_arabic(1, 2)), findsNothing);
    expect(find.text(_french(1, 2)), findsOneWidget);
  });

  testWidgets('the background tool names the background it sets', (
    tester,
  ) async {
    await pumpSheet(tester, surah: 1, verse: 2);
    await openTool(tester, 'background');
    expect(find.text('Fond · Ivoire'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('share-background-5')));
    await tester.pumpAndSettle();

    expect(find.text('Fond · Vert profond'), findsOneWidget);
    final card = tester.widget<Container>(
      find.byKey(const ValueKey('share-card')),
    );
    expect(card.color, const Color(0xFF004A41));
  });

  testWidgets('during Ramadan the night of the season comes first', (
    tester,
  ) async {
    final theme = const MaterialTheme(season: SeasonalTheme.ramadan).light();
    await pumpSheet(tester, surah: 97, verse: 3, theme: theme);
    await openTool(tester, 'background');

    expect(find.text('Fond · Nuit du Ramadan'), findsOneWidget);
    final card = tester.widget<Container>(
      find.byKey(const ValueKey('share-card')),
    );
    expect(card.color, theme.extension<SeasonalDecor>()!.skyStart);

    // The usual backgrounds stay offered after it.
    await tester.tap(find.byKey(const ValueKey('share-background-1')));
    await tester.pumpAndSettle();
    expect(find.text('Fond · Ivoire'), findsOneWidget);
  });

  testWidgets('the card keeps the size of the shared image on any screen', (
    tester,
  ) async {
    for (final size in const [Size(390, 844), Size(1024, 1366)]) {
      await pumpSheet(tester, surah: 1, verse: 2, size: size);
      final card = tester.renderObject<RenderBox>(
        find.descendant(
          of: find.byType(FittedBox),
          matching: find.byType(RepaintBoundary),
        ),
      );
      expect(card.size, const Size(360, 640), reason: '$size');
    }
  });

  testWidgets('the card is signed with the name the app has in each language', (
    tester,
  ) async {
    for (final (code, name) in const [
      ('fr', 'Coran Wolof'),
      ('en', 'Wolof Quran'),
      ('ar', 'القرآن الولوف'),
    ]) {
      await pumpSheet(tester, surah: 1, verse: 2, locale: Locale(code));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('share-card')),
          matching: find.text(name),
        ),
        findsOneWidget,
        reason: code,
      );
    }
  });

  testWidgets('fits a tablet without overflowing', (tester) async {
    await pumpSheet(tester, surah: 1, verse: 2, size: const Size(1024, 1366));
    await tapVerse(tester, 4);
    await done(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('3 / 3'), findsOneWidget);
  });
}
