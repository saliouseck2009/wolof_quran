import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/quiz/quiz_clock.dart';
import 'package:wolof_quran/core/quiz/quiz_haptics.dart';
import 'package:wolof_quran/core/quiz/quiz_motion.dart';
import 'package:wolof_quran/core/quiz/quiz_sounds.dart';
import 'package:wolof_quran/core/quiz/verse_text_service.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/answer_outcome.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_game_usecases.dart';
import 'package:wolof_quran/presentation/cubits/quiz/quiz_game_cubit.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_question_view.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_answer_button.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_story_card.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_text_styles.dart';

import '../../support/quiz/fake_quiz_progress_repository.dart';
import '../../support/quiz/quiz_page_harness.dart';
import '../../support/quiz/sound_log.dart';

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
            translation: (s, a) => 'Et la femme de Pharaon dit',
            onMissing: (_, _) {},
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
    expect(find.text(frenchSpaces('Question 1 ?')), findsOneWidget);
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

    expect(find.text(frenchSpaces('Question 2 ?')), findsOneWidget);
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

  group('motion:', () {
    const frame = Duration(milliseconds: 20);

    /// Plays [time] frame by frame.
    Future<void> play(
      WidgetTester tester,
      Duration time, [
      void Function()? eachFrame,
    ]) async {
      for (var past = Duration.zero; past < time; past += frame) {
        await tester.pump(frame);
        eachFrame?.call();
      }
    }

    final answer = find.byKey(const ValueKey('answer-1'));
    final goOn = find.text('Continuer').hitTestable();

    testWidgets('the answer is saved at the touch, its result comes after a '
        'short suspense, all in half a second', (tester) async {
      final (_, repository) = await _pump(
        tester,
        fakeSession([fakeItem(1), fakeItem(2)]),
      );
      await tester.tap(answer);
      await tester.pump();
      expect(repository.recorded, hasLength(1));

      await play(tester, QuizMotion.suspense - frame);
      expect(_stateOf(tester, 1), QuizAnswerState.selected);
      expect(find.text('Bravo !'), findsNothing);

      await play(tester, QuizMotion.rise + frame * 3);
      expect(_stateOf(tester, 1), QuizAnswerState.correct);
      expect(goOn, findsOneWidget);
      expect(
        QuizMotion.suspense + QuizMotion.rise,
        lessThan(const Duration(milliseconds: 550)),
      );
    });

    testWidgets('a touch skips the suspense, then the arrival of the result', (
      tester,
    ) async {
      await _pump(tester, fakeSession([fakeItem(1), fakeItem(2)]));
      await tester.tap(answer);
      await tester.pump(frame);
      expect(find.text('Bravo !'), findsNothing);

      const outOfTheWay = Offset(5, 200);
      await tester.tapAt(outOfTheWay);
      await tester.pump();
      await tester.pump();
      expect(find.text('Bravo !'), findsOneWidget);
      expect(goOn, findsNothing);

      await tester.tapAt(outOfTheWay);
      await tester.pump();
      expect(goOn, findsOneWidget);
    });

    testWidgets('the page closed during the suspense: the answer is kept', (
      tester,
    ) async {
      final (_, repository) = await _pump(tester, fakeSession([fakeItem(1)]));
      await tester.tap(answer);
      await tester.pump(frame);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(repository.recorded, hasLength(1));
    });

    testWidgets('the next question: the old one is no longer there, the new '
        'one can be answered while it arrives', (tester) async {
      final (_, repository) = await _pump(
        tester,
        fakeSession([fakeItem(1), fakeItem(2)]),
      );
      await tester.tap(answer);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pump();
      await tester.pump(frame * 4);
      expect(find.text(frenchSpaces('Question 1 ?')), findsNothing);
      expect(find.text('Bravo !'), findsNothing);
      final arriving = tester.getTopLeft(answer);

      await tester.tap(answer);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(answer).dx, lessThan(arriving.dx));
      expect(repository.recorded, hasLength(2));
    });

    QuizItem verseItem(int n) => fakeItem(n, game: 'maitrise');

    QuizQuestionChrome verseChrome() => QuizQuestionChrome(
      cardLabel: (_) => 'x',
      cardArabic: (_) => 'الناس',
      cardLead: (_, item) => Text('verse of ${item.questionId}'),
      resultBody: (_, _, item) => Text('result of ${item.questionId}'),
    );

    testWidgets('a verse never moves, asked or among the answers', (
      tester,
    ) async {
      final session = fakeSession([verseItem(1), verseItem(2)]);
      final (cubit, _) = await _pump(tester, session, chrome: verseChrome());
      final watched = [
        for (final item in session.items)
          for (final text in [
            'verse of ${item.questionId}',
            for (final choice in item.choices) choice.text,
          ])
            find.text(text),
      ];
      final places = <Finder, Offset>{};
      void look() {
        for (final text in watched) {
          if (text.evaluate().isEmpty) continue;
          final place = tester.getTopLeft(text);
          expect(places.putIfAbsent(text, () => place), place);
        }
      }

      look();
      // A wrong answer: its frame shakes.
      final frameOf = find
          .descendant(
            of: find.byKey(const ValueKey('answer-0')),
            matching: find.byType(DecoratedBox),
          )
          .first;
      final frames = <double>{};
      await tester.tap(find.byKey(const ValueKey('answer-0')));
      await play(tester, const Duration(milliseconds: 440), () {
        look();
        frames.add(tester.getTopLeft(frameOf).dx);
      });
      expect(frames.length, greaterThan(3));
      await tester.pumpAndSettle();
      expect(find.text('result of ${session.items[0].questionId}'), findsOne);

      cubit.next();
      await play(tester, QuizMotion.turn, look);
      await tester.pumpAndSettle();
      look();
      expect(places, hasLength(watched.length));
    });

    testWidgets('a result that replaces the answers lets their colours be '
        'seen first', (tester) async {
      final session = fakeSession([verseItem(1)]);
      await _pump(tester, session, chrome: verseChrome());
      await tester.tap(answer);
      await play(tester, QuizMotion.shortSuspense + frame * 4);
      expect(_stateOf(tester, 1), QuizAnswerState.correct);
      expect(find.textContaining('result of'), findsNothing);

      await play(tester, QuizMotion.reveal);
      expect(find.textContaining('result of'), findsOneWidget);
      expect(answer, findsNothing);
    });

    for (final (phone, features) in [
      ('Android', const FakeAccessibilityFeatures(disableAnimations: true)),
      ('iPhone', const FakeAccessibilityFeatures(reduceMotion: true)),
    ]) {
      testWidgets('« Réduire les animations » on $phone: no suspense, '
          'nothing moves', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue = features;
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await _pump(tester, fakeSession([fakeItem(1), fakeItem(2)]));
        await tester.tap(answer);
        await tester.pump();
        await tester.pump();
        expect(find.text('Bravo !'), findsOneWidget);
        expect(goOn, findsOneWidget);
        final button = tester.getRect(answer);
        final result = tester.getRect(find.text('Bravo !'));
        await play(tester, QuizMotion.pop, () {
          expect(tester.getRect(answer), button);
          expect(tester.getRect(find.text('Bravo !')), result);
        });

        await tester.tap(goOn);
        await tester.pump();
        final next = find.text(frenchSpaces('Question 2 ?'));
        final place = tester.getRect(next);
        await play(
          tester,
          QuizMotion.turn,
          () => expect(tester.getRect(next), place),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('« Réduire les animations » on $phone: a result that '
          'replaces the answers comes at once', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue = features;
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await _pump(tester, fakeSession([verseItem(1)]), chrome: verseChrome());
        await tester.tap(answer);
        await tester.pump();
        await tester.pump();
        expect(find.textContaining('result of'), findsOneWidget);
      });
    }
  });

  group('vibrations', () {
    late List<String> haptics;

    setUp(() {
      haptics = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(QuizHaptics.channel, (call) async {
            haptics.add(call.method);
            return null;
          });
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(QuizHaptics.channel, null),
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
      expect(haptics, ['light']);

      cubit.next();
      await tester.pumpAndSettle();
      final wrong = session.items[1].choices.indexWhere((c) => !c.correct);
      await tester.tap(find.byKey(ValueKey('answer-$wrong')));
      await tester.pumpAndSettle();
      expect(haptics.last, 'strong');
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

  group('sounds', () {
    QuizQuestionChrome chrome(QuizSounds? sounds) => QuizQuestionChrome(
      cardLabel: (_) => 'x',
      cardArabic: (_) => 'موسى',
      sounds: sounds,
    );

    testWidgets('one for a right answer, one for a mistake, none over a '
        'recitation', (tester) async {
      final log = logQuizSounds();
      var reciting = false;
      final session = fakeSession([fakeItem(1), fakeItem(2), fakeItem(3)]);
      final (cubit, _) = await _pump(
        tester,
        session,
        chrome: chrome(QuizSounds(isReciting: () => reciting)),
      );
      Future<void> answer(int number, {required bool right}) async {
        final choice = session.items[number].choices.indexWhere(
          (c) => c.correct == right,
        );
        await tester.tap(find.byKey(ValueKey('answer-$choice')));
        await tester.pumpAndSettle();
      }

      await answer(0, right: true);
      expect(log, ['right']);
      cubit.next();
      await tester.pumpAndSettle();
      await answer(1, right: false);
      expect(log, ['right', 'wrong']);
      cubit.next();
      await tester.pumpAndSettle();
      reciting = true;
      await answer(2, right: true);
      expect(log, ['right', 'wrong']);
    });

    testWidgets('none when they are off', (tester) async {
      final log = logQuizSounds();
      final session = fakeSession([fakeItem(1)]);
      await _pump(tester, session, chrome: chrome(null));
      await tester.tap(
        find.byKey(ValueKey('answer-${session.items[0].correctIndex}')),
      );
      await tester.pumpAndSettle();
      expect(log, isEmpty);
    });
  });
}
