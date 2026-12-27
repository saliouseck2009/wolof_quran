import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_devine_local_data_source.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_text_keys.dart';
import 'package:wolof_quran/domain/usecases/quiz/start_devine_usecase.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/views/quiz/devine_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/service_locator.dart';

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
            RouteSettings(name: routeOfScreen(route), arguments: arguments),
            h.services,
          ),
        ],
        onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
      ),
    );
  }

  const notice = ValueKey('quiz-language-notice');

  /// The panel under the answers, or `result-1` where it takes their place.
  final result = find.byWidgetPredicate(
    (widget) => switch (widget.key) {
      ValueKey<String>(:final value) => value.startsWith('result-'),
      _ => false,
    },
  );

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

  List<String> shownTexts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.byType(Text, skipOffstage: false),
    ))
      text.data ?? text.textSpan?.toPlainText() ?? '',
  ];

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
        final shown = shownTexts(tester);
        expect(shown, isNotEmpty);
        expect(shown.where(french.hasMatch), isEmpty, reason: '×$scale');
      }
      // What comes with the answer is not on the page before.
      final answer = find.byKey(const ValueKey('answer-0'));
      if (answer.evaluate().isEmpty) return;
      await tester.ensureVisible(answer);
      await tester.pump();
      // By its top: the longest verse is an answer taller than the screen.
      await tester.tapAt(tester.getTopLeft(answer) + const Offset(24, 24));
      await pumpUntilFound(tester, result);
      expect(shownTexts(tester).where(french.hasMatch), isEmpty);
    });
  }

  testWidgets('Devine in English: the question and the note under the '
      'result', (tester) async {
    final h = await openQuizScreens(tester, language: 'en');
    // Read outside the fake clock, or the page and the test wait for ever.
    final catalog = await tester.runAsync(h.devine.catalog);
    final notes = {for (final excerpt in catalog!.excerpts) excerpt.note};
    await locator.reset();
    addTearDown(locator.reset);
    locator
      ..registerSingletonAsync<QuizDevineLocalDataSource>(
        () async => QuizDevineLocalDataSource(h.database.db),
      )
      ..registerSingleton<StartDevineUseCase>(
        StartDevineUseCase(
          devine: h.devine,
          rules: h.rules,
          texts: h.textsRepository,
          progress: h.progress,
          clock: h.clock,
          random: Random(5),
        ),
      );
    await tester.pumpWidget(
      MaterialApp(home: DevinePage(services: h.services)),
    );
    await pumpUntilFound(tester, find.text('Read in silence'));
    await tester.tap(find.text('Read in silence'));
    await pumpUntilFound(
      tester,
      find.text('Which surah is this passage from?'),
    );
    final answer = find.byKey(const ValueKey('answer-0'));
    await tester.ensureVisible(answer);
    await tester.tap(answer);
    await pumpUntilFound(tester, find.byKey(const ValueKey('result-panel')));
    final shown = shownTexts(tester);
    expect(shown.where(notes.contains), hasLength(1));
    expect(shown.where(french.hasMatch), isEmpty);
  });
}
