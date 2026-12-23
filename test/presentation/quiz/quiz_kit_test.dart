import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/quiz/quiz_colors.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/answer_outcome.dart';
import 'package:wolof_quran/presentation/views/reminders/reminder_widgets.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_emblem.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_answer_button.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_buttons.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_pill.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_stepper.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_result_panel.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_settings_rows.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_sheet.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_status_bar.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_story_card.dart';

const _c = QuizColors.light;
const _longText =
    'Une caravane de passage qui longeait le fleuve au lever du soleil';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 844),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

BoxDecoration _decorationOf(WidgetTester tester, Finder finder) =>
    tester
            .widget<Container>(
              find
                  .descendant(of: finder, matching: find.byType(Container))
                  .first,
            )
            .decoration!
        as BoxDecoration;

Widget _everything() => Column(
  children: [
    const QuizStepper(
      outcomes: [AnswerOutcome.alone, AnswerOutcome.withHelp, null, null],
      current: 3,
    ),
    QuizStepper(outcomes: List.filled(40, null), current: 40),
    const QuizStreakPill(streak: 2),
    QuizStoryCard(
      label: 'Récit de Musa · 2/4',
      arabic: 'موسى',
      child: const Text('Qui recueille le bébé Musa porté par le fleuve ?'),
    ),
    for (final state in QuizAnswerState.values)
      QuizAnswerButton(
        letter: 'A',
        text: _longText,
        state: state,
        onTap: () {},
      ),
    Row(
      children: const [
        Expanded(child: QuizHintButton(label: 'Retirer une réponse')),
        SizedBox(width: 12),
        Expanded(child: QuizHintButton(label: 'Voir le verset')),
      ],
    ),
    QuizResultPanel(
      success: false,
      title: 'Presque !',
      subtitle: 'Bonne réponse : la famille de Pharaon',
      explanation: _longText,
      reference: 'Al Qasas · 28:8',
      note: 'Pas de souci : cette question revient demain dans ta révision.',
      continueLabel: 'Continuer',
      onContinue: () {},
    ),
    const QuizMessageCard(text: 'Le bébé confié au fleuve, sauvé par Allah.'),
  ],
);

void main() {
  group('QuizAnswerButton', () {
    testWidgets('colours follow the state', (tester) async {
      await _pump(
        tester,
        Column(
          children: [
            for (final state in QuizAnswerState.values)
              QuizAnswerButton(
                key: ValueKey(state),
                letter: 'B',
                text: state.name,
                state: state,
              ),
          ],
        ),
      );

      Color borderOf(QuizAnswerState state) =>
          (_decorationOf(tester, find.byKey(ValueKey(state))).border! as Border)
              .top
              .color;

      expect(borderOf(QuizAnswerState.normal), _c.border);
      expect(borderOf(QuizAnswerState.selected), _c.green);
      expect(borderOf(QuizAnswerState.correct), _c.success);
      expect(borderOf(QuizAnswerState.wrong), _c.error);
      expect(
        _decorationOf(
          tester,
          find.byKey(const ValueKey(QuizAnswerState.wrong)),
        ).color,
        _c.errorBackground,
      );
      final removed = tester.widget<Text>(find.text('removed'));
      expect(removed.style!.decoration, TextDecoration.lineThrough);
    });

    testWidgets('a tap calls back; no callback, no tap', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        Column(
          children: [
            QuizAnswerButton(letter: 'A', text: 'active', onTap: () => taps++),
            const QuizAnswerButton(letter: 'B', text: 'inactive'),
          ],
        ),
      );

      await tester.tap(find.text('active'));
      await tester.tap(find.text('inactive'));

      expect(taps, 1);
    });

    testWidgets('touch targets are at least 44 points high', (tester) async {
      await _pump(tester, _everything());

      for (final finder in [
        find.byType(QuizAnswerButton),
        find.byType(QuizHintButton),
        find.byType(QuizPrimaryButton),
      ]) {
        for (final element in finder.evaluate()) {
          expect(
            tester.getSize(find.byWidget(element.widget)).height,
            greaterThanOrEqualTo(44),
          );
        }
      }
    });
  });

  testWidgets('stepper: outcome of each question, the current one numbered', (
    tester,
  ) async {
    await _pump(
      tester,
      const QuizStepper(
        outcomes: [
          AnswerOutcome.alone,
          AnswerOutcome.withHelp,
          AnswerOutcome.wrong,
          null,
          null,
        ],
        current: 4,
      ),
    );

    Color colorAt(int i) =>
        _decorationOf(tester, find.byKey(ValueKey('step-$i'))).color!;

    expect(colorAt(0), _c.success);
    expect(colorAt(1), _c.goldDeep);
    expect(colorAt(2), _c.error);
    expect(colorAt(3), _c.surface);
    expect(colorAt(4), _c.track);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('5'), findsNothing);
  });

  testWidgets('stepper: a long game goes on ten by ten', (tester) async {
    await _pump(
      tester,
      QuizStepper(outcomes: List.filled(20, null), current: 12),
    );

    expect(find.byKey(const ValueKey('step-9')), findsNothing);
    expect(find.byKey(const ValueKey('step-10')), findsOneWidget);
    expect(find.byKey(const ValueKey('step-19')), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('12 / 20'), findsOneWidget);
  });

  testWidgets('result panel: Bravo in green, Presque with its note', (
    tester,
  ) async {
    var continued = 0;
    await _pump(
      tester,
      Column(
        children: [
          QuizResultPanel(
            key: const ValueKey('bravo'),
            success: true,
            title: 'Bravo !',
            subtitle: 'Trouvé seul · 3 d’affilée',
            explanation: 'Explication',
            reference: 'Al Qasas · 28:8',
            continueLabel: 'Continuer',
            onContinue: () => continued++,
          ),
        ],
      ),
    );

    expect(find.text('Bravo !'), findsOneWidget);
    expect(find.text('AL QASAS · 28:8'), findsOneWidget);
    expect(
      _decorationOf(tester, find.byKey(const ValueKey('bravo'))).color,
      _c.successBackground,
    );
    await tester.tap(find.text('Continuer'));
    expect(continued, 1);
  });

  testWidgets('revision card is neutral brown, story card green', (
    tester,
  ) async {
    await _pump(
      tester,
      Column(
        children: const [
          QuizStoryCard(
            key: ValueKey('story'),
            label: 'Récit de Musa · 1/4',
            arabic: 'موسى',
            child: Text('q'),
          ),
          QuizStoryCard(
            key: ValueKey('revision'),
            label: 'Révision',
            arabic: 'مراجعة',
            tone: QuizCardTone.revision,
            child: Text('q'),
          ),
        ],
      ),
    );

    LinearGradient gradientOf(String key) =>
        (tester
                .widgetList<Container>(
                  find.descendant(
                    of: find.byKey(ValueKey(key)),
                    matching: find.byType(Container),
                  ),
                )
                .map((c) => c.decoration)
                .whereType<BoxDecoration>()
                .firstWhere((d) => d.gradient != null)
                .gradient
            as LinearGradient);

    expect(gradientOf('story').colors, [_c.green, _c.greenDark]);
    expect(gradientOf('revision').colors, [
      _c.revisionHeader,
      _c.revisionHeaderEnd,
    ]);
    expect(find.text('RÉVISION'), findsOneWidget);
  });

  testWidgets('nothing overflows at 320 wide with a large system font', (
    tester,
  ) async {
    await _pump(tester, _everything(), width: 320, textScale: 2);

    expect(tester.takeException(), isNull);
  });

  testWidgets('the quiz sheet shows its content and scrolls', (tester) async {
    await _pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showQuizSheet<void>(
            context: context,
            builder: (_) => Column(
              children: [for (var i = 0; i < 30; i++) Text('line $i')],
            ),
          ),
          child: const Text('open'),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('line 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an answer can be chosen with a screen reader', (tester) async {
    var taps = 0;
    await _pump(
      tester,
      QuizAnswerButton(letter: 'A', text: 'Le feu', onTap: () => taps++),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('A. Le feu'));
    expect(
      node.getSemanticsData().hasAction(SemanticsAction.tap),
      isTrue,
      reason: 'the label must not hide the action',
    );
    tester.semantics.tap(find.semantics.byLabel('A. Le feu'));
    expect(taps, 1);
  });

  testWidgets('a round action of the reminders too', (tester) async {
    await _pump(
      tester,
      ReminderRoundAction(icon: Icons.share, label: 'Partager', onTap: () {}),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Partager'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
  });

  testWidgets('the whole switch row toggles, not only the switch', (
    tester,
  ) async {
    final values = <bool>[];
    await _pump(
      tester,
      QuizSwitchRow(title: 'Chrono', value: false, onChanged: values.add),
    );
    await tester.tap(find.text('Chrono'));
    expect(values, [true]);
    await tester.tap(find.byType(Switch));
    expect(values, [true, true]);
  });

  testWidgets('nothing scrolls under the clock', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 50);
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: QuizStatusBar(
          color: _c.greenDark,
          child: ListView(children: const [SizedBox(height: 2000)]),
        ),
      ),
    );
    final band = find.byKey(const ValueKey('quiz-status-band'));
    expect(band, findsNothing, reason: 'the header is whole at rest');
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(tester.getRect(band), const Rect.fromLTWH(0, 0, 800, 50));
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(band, findsNothing);
  });

  testWidgets('the emblem is an icon in a circle', (tester) async {
    await _pump(tester, const QuizEmblem(icon: Icons.bolt_rounded, size: 80));

    expect(find.byIcon(Icons.bolt_rounded), findsOneWidget);
    expect(tester.getSize(find.byType(QuizEmblem)), const Size(80, 80));
  });
}
