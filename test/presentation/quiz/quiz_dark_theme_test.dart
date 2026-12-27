import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/config/theme/theme.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/presentation/views/quiz/medal_pages.dart';

import '../../support/quiz/fit_phones.dart';
import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';
import '../../support/quiz/quiz_screens.dart';

/// Part of the pixels of [boundary] that are almost white.
Future<double> _whiteShare(RenderRepaintBoundary boundary) async {
  final image = await boundary.toImage(pixelRatio: 0.5);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  final Uint8List bytes = data!.buffer.asUint8List();
  var white = 0;
  for (var i = 0; i < bytes.length; i += 4) {
    if (bytes[i] > 215 && bytes[i + 1] > 215 && bytes[i + 2] > 200) white++;
  }
  return white / (bytes.length / 4);
}

void main() {
  late QuizGameHarness h;

  setUpAll(() async {
    await initializeDateFormatting('fr');
    // The test font draws solid blocks, which would count as light surfaces.
    await loadAppFonts();
  });

  Future<void> setUpPages(WidgetTester tester) async {
    h = await openQuizScreens(tester);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<double> whiteShareOf(
    WidgetTester tester,
    ThemeData theme,
    String route,
    Object? arguments,
    Finder ready,
  ) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          key: UniqueKey(),
          debugShowCheckedModeBanner: false,
          theme: theme,
          onGenerateInitialRoutes: (_) => [
            quizTestRoutes(
              RouteSettings(name: routeOfScreen(route), arguments: arguments),
              h.services,
            ),
          ],
          onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
        ),
      ),
    );
    await pumpUntilFound(tester, ready);
    await tester.pump(const Duration(seconds: 1));
    final share = await tester.runAsync(
      () => _whiteShare(
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary,
      ),
    );
    return share!;
  }

  testWidgets('no page keeps a light surface in the dark theme', (
    tester,
  ) async {
    await setUpPages(tester);
    final light = <String, double>{};
    for (final MapEntry(key: route, value: (arguments, text))
        in quizScreens.entries) {
      final share = await whiteShareOf(
        tester,
        const MaterialTheme().dark(),
        route,
        arguments,
        find.textContaining(text),
      );
      light[route] = share;
    }
    // The texts and the icons alone stay under 5 %; a light card or page is
    // far above.
    light.removeWhere((_, share) => share < 0.05);
    expect(light, isEmpty);
  });

  testWidgets('the shared image stays light: its reader has another theme', (
    tester,
  ) async {
    await setUpPages(tester);
    await whiteShareOf(
      tester,
      const MaterialTheme().dark(),
      MedalSharePage.routeName,
      const MedalArguments('adam'),
      find.byType(MedalShareImage),
    );
    final title = tester.widget<Text>(
      find.descendant(
        of: find.byType(MedalShareImage),
        matching: find.text('Adam'),
      ),
    );
    expect(title.style!.color!.computeLuminance(), lessThan(0.1));
  });
}
