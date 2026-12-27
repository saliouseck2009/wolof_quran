import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/presentation/views/quiz/daily_question_page.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_end_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_answer_button.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_buttons.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_layout.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_result_panel.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_story_card.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_text_styles.dart';

import '../../support/quiz/fit_phones.dart';
import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';
import '../../support/quiz/quiz_screens.dart';

/// The quiz on small phones, on phones held sideways and on tablets: the
/// content stays in a column of a readable width, clear of the notch, and
/// nothing overflows.
void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await loadAppFonts();
  });

  void screen(WidgetTester tester, Size size, {double notch = 0}) {
    final insets = FakeViewPadding(left: notch, right: notch);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1
      ..padding = insets
      ..viewPadding = insets;
    addTearDown(tester.view.reset);
  }

  Future<void> open(
    WidgetTester tester,
    QuizGameHarness h,
    String route, {
    ValueNotifier<double>? textScale,
  }) async {
    final (arguments, ready) = quizScreens[route]!;
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        builder: (context, child) => ValueListenableBuilder(
          valueListenable: textScale ?? ValueNotifier(1.0),
          builder: (context, scale, _) => MediaQuery.withClampedTextScaling(
            minScaleFactor: scale,
            child: child!,
          ),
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
    await pumpUntilFound(
      tester,
      find.textContaining(ready, skipOffstage: false),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  const sizes = [
    ('small phone, larger text', Size(320, 568), 0.0, 1.3),
    ('tablet', Size(820, 1180), 0.0, 1.0),
    ('tablet held sideways', Size(1180, 820), 0.0, 1.0),
    ('large tablet, large text', Size(1366, 1024), 0.0, 1.5),
    ('phone held sideways', Size(844, 390), 59.0, 1.0),
    ('phone held sideways, large text', Size(740, 360), 0.0, 2.0),
  ];

  /// The texts and the buttons on screen that leave the column.
  List<String> outside(String route, Size size, double notch) {
    final sideways = route == DailyQuestionPage.routeName && size.height < 500;
    final widest = QuizLayout.pageWidth(
      sideways ? QuizLayout.sideBySide : QuizLayout.cards,
    );
    final free = size.width - 2 * notch;
    final left = notch + (free > widest ? (free - widest) / 2 : 0);
    // The bar of the app, on two pages, keeps the edges of the window, and
    // a row of filters may scroll sideways.
    final texts = find
        .byElementPredicate(
          (element) =>
              element.widget is Text &&
              element.findAncestorWidgetOfExactType<AppBar>() == null &&
              Scrollable.maybeOf(element)?.axisDirection != AxisDirection.right,
        )
        .evaluate();
    final found = <String>[];
    for (final element in texts) {
      final box = element.renderObject! as RenderBox;
      final start = box.localToGlobal(Offset.zero).dx;
      final end = box.localToGlobal(Offset(box.size.width, 0)).dx;
      if (start < left - 0.5 || end > size.width - left + 0.5) {
        found.add('« ${(element.widget as Text).data} »');
      }
    }
    for (final button in find.byType(QuizPrimaryButton).evaluate()) {
      final width = (button.renderObject! as RenderBox).size.width;
      if (width > widest) found.add('button $width');
    }
    return found;
  }

  for (final route in quizScreens.keys) {
    testWidgets('$route keeps its content in the column at every size', (
      tester,
    ) async {
      final h = await openQuizScreens(tester);
      final scale = ValueNotifier(1.0);
      addTearDown(scale.dispose);
      screen(tester, const Size(390, 844));
      await open(tester, h, route, textScale: scale);
      // Opened once, then the window changes: it is also a rotation.
      for (final (name, size, notch, textScale) in sizes) {
        screen(tester, size, notch: notch);
        scale.value = textScale;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull, reason: name);
        expect(outside(route, size, notch), isEmpty, reason: name);
      }
    });
  }

  testWidgets('phone held sideways: the answers are next to the question', (
    tester,
  ) async {
    final h = await openQuizScreens(tester);
    screen(tester, const Size(844, 390), notch: 59);
    await open(tester, h, DailyQuestionPage.routeName);
    final card = tester.getRect(find.byType(QuizStoryCard));
    final first = tester.getRect(find.byType(QuizAnswerButton).first);
    expect(first.left, greaterThan(card.right));
    expect(first.top, card.top);
    expect(find.byType(QuizAnswerButton).hitTestable(), findsNWidgets(3));

    // The colours reach the edges of the window, past the notch.
    void fillsTheWidth(Finder block) {
      final rect = tester.getRect(block);
      expect((rect.left, rect.right), (0, 844));
    }

    fillsTheWidth(
      find
          .ancestor(
            of: find.byKey(const ValueKey('quiz-close')),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    await tapAndSettle(
      tester,
      find.byType(QuizAnswerButton).first,
      until: find.byType(QuizResultPanel),
    );
    fillsTheWidth(find.byType(QuizResultPanel));
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone held upright: the answers are under the question', (
    tester,
  ) async {
    final h = await openQuizScreens(tester);
    screen(tester, const Size(360, 640));
    await open(tester, h, DailyQuestionPage.routeName);
    final card = tester.getRect(find.byType(QuizStoryCard));
    final first = tester.getRect(find.byType(QuizAnswerButton).first);
    expect(card.left, 20);
    expect(card.right, 340);
    expect(first.left, 20);
    expect(first.top, greaterThan(card.bottom));
  });

  group('« Continuer » under a long explanation', () {
    Future<void> pumpPanel(WidgetTester tester, double textScale) =>
        tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: tester.view.physicalSize,
                textScaler: TextScaler.linear(textScale),
              ),
              child: Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: QuizResultPanel(
                    success: false,
                    title: 'Presque !',
                    subtitle: 'Bonne réponse : Al-Qasas',
                    explanation: 'Une longue explication. ' * 40,
                    reference: 'Al-Qasas · 28:7',
                    note: 'Cette question reviendra dans ta révision.',
                    continueLabel: 'Continuer',
                    onContinue: () {},
                    secondaryLabel: 'Terminer',
                    onSecondary: () {},
                  ),
                ),
              ),
            ),
          ),
        );

    for (final size in const [Size(320, 568), Size(360, 640), Size(740, 360)]) {
      testWidgets('stays in sight at $size', (tester) async {
        screen(tester, size);
        await pumpPanel(tester, 1);
        expect(tester.takeException(), isNull);
        expect(find.text('Continuer').hitTestable(), findsOneWidget);
        expect(find.text('Terminer').hitTestable(), findsOneWidget);
        expect(
          tester.getSize(find.byType(QuizResultPanel)).height,
          lessThanOrEqualTo(size.height * 0.75),
        );
      });

      testWidgets('scrolls with it at $size when the text is twice as large', (
        tester,
      ) async {
        screen(tester, size);
        await pumpPanel(tester, 2);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(find.text('Continuer'), 200);
        await tester.pump();
        expect(find.text('Continuer').hitTestable(), findsOneWidget);
      });
    }
  });

  test('a lone « ? » never goes to the next line', () {
    expect(
      frenchSpaces('Qui dit : « Va ! » ; et quand ?'),
      'Qui dit\u00A0: «\u00A0Va\u00A0!\u00A0»\u00A0; et quand\u00A0?',
    );
    expect(frenchSpaces('QUESTION · 30 S'), 'QUESTION · 30\u00A0S');
    expect(
      frenchSpaces('30 sourates, verset 2:30'),
      '30 sourates, verset 2:30',
    );
  });

  testWidgets('the end of a revision keeps its button on the smallest screen '
      'with a doubled font', (tester) async {
    late QuizGameHarness h;
    late QuizSession revision;
    await tester.runAsync(() async {
      h = await QuizGameHarness.create();
      var game = await h.startManche('m-adam-1');
      while (game.current != null) {
        game = (await h.answer(game, correct: false)).session;
      }
      h.nextDay();
      revision = (await h.startRevision())!;
      while (revision.current != null) {
        revision = (await h.answer(revision, correct: true)).session;
      }
    });
    addTearDown(() => tester.runAsync(h.dispose));
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1
      ..padding = const FakeViewPadding(top: 20)
      ..viewPadding = const FakeViewPadding(top: 20);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        initialRoute: '/start',
        onGenerateRoute: (settings) => settings.name == '/start'
            ? MaterialPageRoute(builder: (_) => const SizedBox())
            : quizTestRoutes(settings, h.services),
      ),
    );
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed(
          RevisionEndPage.routeName,
          arguments: RevisionEndArguments(revision),
        );
    await pumpUntilFound(tester, find.text('Terminer'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);

    // The answers can still be read, under the title.
    final last = find.byKey(
      ValueKey('end-${revision.items.last.knowledgeKey.value}'),
    );
    await tester.scrollUntilVisible(last, 200);
    await tester.tap(find.text('Terminer'));
    await tester.pumpAndSettle();
    expect(find.byType(RevisionEndPage), findsNothing);
  });
}
