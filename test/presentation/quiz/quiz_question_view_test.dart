import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/quiz/quiz_clock.dart';
import 'package:wolof_quran/core/quiz/verse_text_service.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/answer_outcome.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_game_usecases.dart';
import 'package:wolof_quran/presentation/cubits/quiz/quiz_game_cubit.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_question_view.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_answer_button.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_story_card.dart';

import '../../support/quiz/fake_quiz_progress_repository.dart';
import '../../support/quiz/quiz_page_harness.dart';

final QuizTexts _texts = sourceTexts();

Future<(QuizGameCubit, FakeQuizProgressRepository)> _pump(
  WidgetTester tester,
  QuizSession session, {
  QuizQuestionChrome? chrome,
}) async {
  final repository = FakeQuizProgressRepository(session);
  final clock = QuizClock(clock: Clock.fixed(DateTime(2026, 12, 14, 10)));
  final cubit = QuizGameCubit(
    session,
    record: RecordAnswerUseCase(repository, clock),
    saveHelp: SaveHelpUseCase(repository),
    clock: clock,
    random: Random(1),
  );
  addTearDown(cubit.close);
  await tester.pumpWidget(
    MaterialApp(
      home: BlocProvider.value(
        value: cubit,
        child: QuizQuestionView(
          texts: _texts,
          verses: VerseTextService(
            frenchVerse: (s, a) => 'Et la femme de Pharaon dit',
            onMissingFrench: (_, _) {},
          ),
          chrome:
              chrome ??
              QuizQuestionChrome(
                cardLabel: (state) => _texts.get('question', 'carte_recit', {
                  'prophete': 'Musa',
                  'n': state.number,
                  'total': state.session.items.length,
                }),
                cardArabic: (_) => 'موسى',
              ),
          onClose: () {},
        ),
      ),
    ),
  );
  return (cubit, repository);
}

QuizAnswerState _stateOf(WidgetTester tester, int i) =>
    tester.widget<QuizAnswerButton>(find.byKey(ValueKey('answer-$i'))).state;

void main() {
  testWidgets('FunQuestion: card, question, 3 answers and both helps', (
    tester,
  ) async {
    await _pump(tester, fakeSession([fakeItem(1), fakeItem(2)]));

    expect(find.text('RÉCIT DE MUSA · 1/2'), findsOneWidget);
    expect(find.text('موسى'), findsOneWidget);
    expect(find.text('Question 1 ?'), findsOneWidget);
    expect(find.byType(QuizAnswerButton), findsNWidgets(3));
    expect(find.text('Un coup de pouce ?'), findsOneWidget);
    expect(find.text('Retirer une réponse'), findsOneWidget);
    expect(find.text('Voir le verset'), findsOneWidget);
  });

  testWidgets('« Voir le verset » is hidden when the question has no hint', (
    tester,
  ) async {
    await _pump(tester, fakeSession([fakeItem(1, hint: false)]));

    expect(find.text('Voir le verset'), findsNothing);
    expect(find.text('Retirer une réponse'), findsOneWidget);
  });

  testWidgets('a double tap records one answer only', (tester) async {
    final (_, repository) = await _pump(tester, fakeSession([fakeItem(1)]));
    repository.gate = Completer<void>();

    await tester.tap(find.text('Juste 1'));
    await tester.pump();
    await tester.tap(find.text('Juste 1'));
    await tester.tap(find.text('Faux 1 a'));
    await tester.pump();
    expect(_stateOf(tester, 1), QuizAnswerState.selected);

    repository.gate!.complete();
    await tester.pumpAndSettle();

    expect(repository.recorded, hasLength(1));
    expect(find.text('Bravo !'), findsOneWidget);
  });

  testWidgets('a right answer: Bravo, « Trouvé seul », then the next one', (
    tester,
  ) async {
    await _pump(tester, fakeSession([fakeItem(1), fakeItem(2)]));

    await tester.tap(find.text('Juste 1'));
    await tester.pumpAndSettle();

    expect(find.text('Bravo !'), findsOneWidget);
    expect(find.text('Trouvé seul'), findsOneWidget);
    expect(find.text('Explication 1'), findsOneWidget);
    expect(find.text('AL QASAS · 28:8'), findsOneWidget);
    expect(_stateOf(tester, 1), QuizAnswerState.correct);
    expect(_stateOf(tester, 0), QuizAnswerState.removed);

    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(find.text('Question 2 ?'), findsOneWidget);
    expect(find.text('RÉCIT DE MUSA · 2/2'), findsOneWidget);
  });

  testWidgets('a wrong answer: Presque, the right answer, the revision note', (
    tester,
  ) async {
    await _pump(tester, fakeSession([fakeItem(1)]));

    await tester.tap(find.text('Faux 1 b'));
    await tester.pumpAndSettle();

    expect(find.text('Presque !'), findsOneWidget);
    expect(find.text('Bonne réponse : Juste 1'), findsOneWidget);
    expect(
      find.text('Cette question reviendra dans ta révision.'),
      findsOneWidget,
    );
    expect(_stateOf(tester, 2), QuizAnswerState.wrong);
    expect(_stateOf(tester, 1), QuizAnswerState.correct);
  });

  testWidgets('the streak shows « 2 d’affilée » and the x2 pill', (
    tester,
  ) async {
    await _pump(tester, fakeSession([fakeItem(1), fakeItem(2), fakeItem(3)]));

    await tester.tap(find.text('Juste 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Juste 2'));
    await tester.pumpAndSettle();

    expect(find.text('Trouvé seul · 2 d’affilée'), findsOneWidget);
    expect(find.text('x2'), findsOneWidget);
  });

  testWidgets('« Retirer une réponse » removes a wrong one, saved at once', (
    tester,
  ) async {
    final (cubit, repository) = await _pump(tester, fakeSession([fakeItem(1)]));

    await tester.tap(find.text('Retirer une réponse'));
    await tester.pumpAndSettle();

    final removed = cubit.state.help.removedChoice!;
    expect(removed, isNot(1));
    expect(_stateOf(tester, removed), QuizAnswerState.removed);
    expect(repository.savedHelps.single.removedChoice, removed);

    // A second removal does nothing; the removed answer cannot be chosen.
    await tester.tap(find.text('Retirer une réponse'));
    await tester.tap(find.byKey(ValueKey('answer-$removed')));
    await tester.pumpAndSettle();
    expect(repository.savedHelps, hasLength(1));
    expect(repository.recorded, isEmpty);

    await tester.tap(find.text('Juste 1'));
    await tester.pumpAndSettle();
    expect(find.text('Trouvé avec un indice'), findsOneWidget);
  });

  testWidgets('« Voir le verset » opens FunQVerset and counts as a help', (
    tester,
  ) async {
    final (_, repository) = await _pump(tester, fakeSession([fakeItem(1)]));

    await tester.tap(find.text('Voir le verset'));
    await tester.pumpAndSettle();

    expect(find.text('Le verset'), findsOneWidget);
    expect(find.text('Al Qasas · 28:9'), findsOneWidget);
    expect(find.text('Et la femme de Pharaon dit'), findsOneWidget);
    expect(find.textContaining('avec un indice'), findsOneWidget);
    expect(repository.savedHelps.single.verseShown, isTrue);

    await tester.tap(find.text('Revenir à la question'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Juste 1'));
    await tester.pumpAndSettle();

    expect(repository.current.answers.single.outcome, AnswerOutcome.withHelp);
  });

  testWidgets('a resumed game keeps the help used before closing', (
    tester,
  ) async {
    await _pump(
      tester,
      fakeSession([
        fakeItem(1),
      ], pendingHelp: const HelpUsage(removedChoice: 2)),
    );

    expect(_stateOf(tester, 2), QuizAnswerState.removed);

    await tester.tap(find.text('Juste 1'));
    await tester.pumpAndSettle();
    expect(find.text('Trouvé avec un indice'), findsOneWidget);
  });

  testWidgets('a revision shows « Formulée autrement » and the progress', (
    tester,
  ) async {
    await _pump(
      tester,
      fakeSession(
        [fakeItem(1, reformulated: true), fakeItem(2)],
        params: QuizGameParams.revision,
        kind: QuizSessionKind.revision,
      ),
      chrome: QuizQuestionChrome(
        cardLabel: (_) => _texts.get('question', 'revision_label'),
        cardArabic: (_) => _texts.get('question', 'revision_arabe'),
        tone: QuizCardTone.revision,
      ),
    );

    expect(find.text('RÉVISION'), findsOneWidget);
    expect(find.text('مراجعة'), findsOneWidget);
    expect(find.text('FORMULÉE AUTREMENT'), findsOneWidget);
    expect(findStep(1, 2), findsOneWidget);
  });

  testWidgets('the last answer ends the game', (tester) async {
    final (cubit, _) = await _pump(tester, fakeSession([fakeItem(1)]));

    await tester.tap(find.text('Juste 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(cubit.state.phase, QuizGamePhase.finished);
  });

  group('vibrations', () {
    late List<String> haptics;

    setUp(() {
      haptics = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              haptics.add('${call.arguments}');
            }
            return null;
          });
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    QuizQuestionChrome chrome({required bool vibrations}) => QuizQuestionChrome(
      cardLabel: (_) => 'x',
      cardArabic: (_) => 'موسى',
      vibrations: vibrations,
    );

    testWidgets('a light tap for a right answer, a strong one for a mistake', (
      tester,
    ) async {
      final session = fakeSession([fakeItem(1), fakeItem(2)]);
      final (cubit, _) = await _pump(
        tester,
        session,
        chrome: chrome(vibrations: true),
      );
      final right = session.items[0].correctIndex;
      await tester.tap(find.byKey(ValueKey('answer-$right')));
      await tester.pumpAndSettle();
      expect(haptics, ['HapticFeedbackType.lightImpact']);

      cubit.next();
      await tester.pumpAndSettle();
      final wrong = session.items[1].choices.indexWhere((c) => !c.correct);
      await tester.tap(find.byKey(ValueKey('answer-$wrong')));
      await tester.pumpAndSettle();
      expect(haptics.last, 'HapticFeedbackType.heavyImpact');
    });

    testWidgets('switched off: no vibration', (tester) async {
      final session = fakeSession([fakeItem(1)]);
      await _pump(tester, session, chrome: chrome(vibrations: false));
      await tester.tap(
        find.byKey(ValueKey('answer-${session.items[0].correctIndex}')),
      );
      await tester.pumpAndSettle();
      expect(haptics, isEmpty);
    });
  });
}
