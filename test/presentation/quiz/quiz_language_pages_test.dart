import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_text_keys.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';

import '../../support/quiz/fit_phones.dart';
import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';
import '../../support/quiz/quiz_screens.dart';

/// The quiz when the app is in another language than French.
void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    await loadAppFonts();
  });

  Future<void> open(
    WidgetTester tester,
    QuizGameHarness h,
    String route,
    String app, {
    double scale = 1,
  }) async {
    final (arguments, _) = quizScreens[route]!;
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        locale: Locale(app),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: scale,
          child: child!,
        ),
        onGenerateInitialRoutes: (_) => [
          quizTestRoutes(
            RouteSettings(name: route, arguments: arguments),
            h.services,
          ),
        ],
        onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
      ),
    );
  }

  const notice = ValueKey('quiz-language-notice');

  for (final (app, quiz, shown) in [
    ('fr', 'fr', false),
    ('en', 'fr', true),
    ('ar', 'fr', true),
    ('en', 'en', false),
  ]) {
    testWidgets('app in $app, quiz in $quiz: the home '
        '${shown ? 'says why' : 'says nothing about it'}', (tester) async {
      final h = await openQuizScreens(tester, language: quiz);
      await open(tester, h, QuizHomePage.routeName, app);
      final texts = (await tester.runAsync(h.textsRepository.texts))!;
      expect(texts.language, quiz);
      await pumpUntilFound(
        tester,
        find.text(texts.of(QuizTextKeys.accueilChoisisTonJeu)),
      );
      expect(find.byKey(notice), shown ? findsOneWidget : findsNothing);
    });
  }

  final french = RegExp('[éèêàùçôûœ«»]');

  for (final route in quizScreens.keys) {
    testWidgets('$route in English: no French left, nothing cut on a small '
        'phone with large text', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = await openQuizScreens(tester, language: 'en');
      for (final scale in [1.0, 1.6]) {
        await open(tester, h, route, 'en', scale: scale);
        await pumpUntilFound(tester, find.byType(Text, skipOffstage: false));
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        final shown = [
          for (final text in tester.widgetList<Text>(
            find.byType(Text, skipOffstage: false),
          ))
            text.data ?? text.textSpan?.toPlainText() ?? '',
        ];
        expect(shown, isNotEmpty);
        expect(shown.where(french.hasMatch), isEmpty, reason: '×$scale');
      }
    });
  }
}
