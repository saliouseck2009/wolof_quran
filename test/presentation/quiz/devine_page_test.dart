import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_devine_local_data_source.dart';
import 'package:wolof_quran/data/repositories/quiz/devine_repository_impl.dart';
import 'package:wolof_quran/domain/usecases/quiz/start_devine_usecase.dart';
import 'package:wolof_quran/presentation/views/quiz/devine_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_answer_button.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_verse_box.dart';
import 'package:wolof_quran/service_locator.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  testWidgets('reading series opens a question and records its answer', (
    tester,
  ) async {
    late QuizGameHarness harness;
    await tester.runAsync(() async {
      harness = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'devine', 'audio'],
      );
    });
    addTearDown(() => tester.runAsync(harness.dispose));
    await locator.reset();
    addTearDown(locator.reset);
    locator.registerSingletonAsync<QuizDevineLocalDataSource>(
      () async => QuizDevineLocalDataSource(harness.database.db),
    );
    locator.registerSingleton<StartDevineUseCase>(
      StartDevineUseCase(
        devine: DevineRepositoryImpl(harness.dist.store),
        rules: harness.rules,
        texts: harness.services.textsRepository,
        progress: harness.progress,
        clock: harness.clock,
        random: Random(5),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(home: DevinePage(services: harness.services)),
    );
    await pumpUntilFound(tester, find.text('Lire en silence'));
    await tester.tap(find.text('Lire en silence'));
    await pumpUntilFound(
      tester,
      find.text('De quelle sourate vient cet extrait ?'),
    );
    for (var question = 1; question <= 10; question++) {
      expect(find.text('NIVEAU FACILE · $question / 10'), findsOneWidget);
      // The verse in its own box, in the font of the mushaf.
      expect(find.byType(QuizVerseBox), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.style?.fontFamily == 'Hafs' &&
              (widget.textSpan?.toPlainText().contains('\u06DD') ?? false),
        ),
        findsOneWidget,
      );
      // The answers of the other games, with the Arabic name.
      expect(
        tester
            .widgetList<QuizAnswerButton>(find.byType(QuizAnswerButton))
            .map((answer) => (answer.letter, answer.arabicName != null)),
        [('A', true), ('B', true), ('C', true)],
      );
      final choice = find.byKey(const ValueKey('answer-0'));
      await tester.ensureVisible(choice);
      await tester.tap(choice);
      await pumpUntilFound(tester, find.byKey(const ValueKey('result-panel')));
      // Still shown with the result, now with its reference.
      expect(find.byType(QuizVerseBox), findsOneWidget);
      await tester.ensureVisible(find.text('Continuer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await pumpUntilFound(
        tester,
        find.text(
          question == 10
              ? 'Série terminée !'
              : 'NIVEAU FACILE · ${question + 1} / 10',
        ),
      );
    }
    expect(find.text('Série terminée !'), findsOneWidget);
    await pumpUntilFound(tester, find.textContaining('Record :'));
    final stats = await tester.runAsync(
      () => locator.getAsync<QuizDevineLocalDataSource>().then(
        (source) => source.currentStats('lecture'),
      ),
    );
    expect(stats!.level, 'facile');
  });

  testWidgets('recette D3: choice, question and result fit 320 wide with a '
      'doubled font', (tester) async {
    late QuizGameHarness harness;
    await tester.runAsync(() async {
      harness = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'devine', 'audio'],
      );
    });
    addTearDown(() => tester.runAsync(harness.dispose));
    await locator.reset();
    addTearDown(locator.reset);
    locator.registerSingletonAsync<QuizDevineLocalDataSource>(
      () async => QuizDevineLocalDataSource(harness.database.db),
    );
    locator.registerSingleton<StartDevineUseCase>(
      StartDevineUseCase(
        devine: DevineRepositoryImpl(harness.dist.store),
        rules: harness.rules,
        texts: harness.services.textsRepository,
        progress: harness.progress,
        clock: harness.clock,
        random: Random(5),
      ),
    );
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(2),
        ),
        child: MaterialApp(home: DevinePage(services: harness.services)),
      ),
    );
    await pumpUntilFound(tester, find.text('Lire en silence'));
    await tester.ensureVisible(find.text('Lire en silence'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lire en silence'));
    await pumpUntilFound(tester, find.text('NIVEAU FACILE · 1 / 10'));
    final choice = find.byKey(const ValueKey('answer-0'));
    await tester.scrollUntilVisible(
      choice,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(choice);
    await tester.pumpAndSettle();
    await tester.tap(choice);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
    await pumpUntilFound(tester, find.byKey(const ValueKey('result-panel')));
    await tester.pump(const Duration(milliseconds: 500));
    // Overflows are reported by the framework and fail the test.
  });
}
