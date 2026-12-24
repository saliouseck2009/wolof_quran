import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/quiz/quiz_motion.dart';
import 'package:wolof_quran/domain/usecases/quiz/challenge_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/collection_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/question_pool.dart';
import 'package:wolof_quran/presentation/cubits/quiz/quiz_game_cubit.dart';
import 'package:wolof_quran/presentation/views/quiz/challenge_end_page.dart';
import 'package:wolof_quran/presentation/views/quiz/challenge_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/challenge_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_question_view.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_settings_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  late QuizGameHarness h;
  final question = find.byType(QuizQuestionView);

  Future<void> create(WidgetTester tester) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates'],
        enabledGames: {'defi', 'collection'},
      );
      // Cached futures must start outside the fake clock.
      await h.services.quizHome();
      await h.challenge.load();
      await h.services.resources();
    });
    addTearDown(() => tester.runAsync(h.dispose));
  }

  Future<void> open(WidgetTester tester, Widget page, {double scale = 1}) =>
      tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: page,
          onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
        ),
      );

  void size(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  QuizGameState state(WidgetTester tester) =>
      BlocProvider.of<QuizGameCubit>(tester.element(question)).state;

  /// Starts a game from the start page.
  Future<void> play(WidgetTester tester, {double scale = 1}) async {
    await open(tester, ChallengePage(services: h.services), scale: scale);
    await pumpUntilFound(tester, find.text('Lancer le défi'));
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('defi-start')),
      until: question,
    );
  }

  Future<void> wrong(WidgetTester tester) async {
    final index = state(tester).item!.choices.indexWhere((c) => !c.correct);
    await tapAndSettle(
      tester,
      find.byKey(ValueKey('answer-$index')),
      until: find.byKey(const ValueKey('result-panel')),
    );
    expect(find.byKey(const ValueKey('quiz-report')), findsOneWidget);
  }

  Future<void> right(WidgetTester tester) async {
    final number = state(tester).number;
    await tapAndSettle(
      tester,
      find.byKey(ValueKey('answer-${state(tester).item!.correctIndex}')),
      until: find.byKey(const ValueKey('defi-right')),
    );
    await tester.pump(const Duration(seconds: 1));
    await pumpUntilFound(tester, find.text('Question ${number + 1}'));
  }

  Future<void> goOn(WidgetTester tester, Finder until) =>
      tapAndSettle(tester, find.text('Continuer'), until: until);

  /// The score of the end page goes up to its value.
  Future<void> expectScore(WidgetTester tester, String score) async {
    await tester.pump(const Duration(seconds: 2));
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('defi-score'))).data,
      score,
    );
  }

  testWidgets('from the home: a right answer goes on by itself, three '
      'mistakes end the game on its record', (tester) async {
    await create(tester);
    size(tester, const Size(390, 1600));
    await open(tester, QuizHomePage(services: h.services));
    await pumpUntilFound(tester, find.byKey(const ValueKey('home-defi')));
    expect(find.text('Va le plus loin possible'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('home-defi')),
      until: find.text('Lancer le défi'),
    );
    expect(find.text('Pas encore de record'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('defi-start')),
      until: question,
    );
    expect(find.byKey(const ValueKey('defi-timer')), findsNothing);
    expect(find.text('0 bonne réponse'), findsOneWidget);
    expect(find.textContaining(RegExp('DE [AEIOUY]')), findsNothing);
    expect(find.text("Un coup de pouce ?"), findsNothing);
    await right(tester);
    expect(find.text('1 bonne réponse'), findsOneWidget);
    await right(tester);
    await wrong(tester);
    expect(find.text('Une vie en moins'), findsOneWidget);
    expect(find.textContaining('Il te reste 2 vies.'), findsOneWidget);
    expect(find.text('-1'), findsOneWidget);
    await goOn(tester, find.text('Question 4'));
    await wrong(tester);
    expect(find.textContaining("Plus qu'une vie."), findsOneWidget);
    await goOn(tester, find.text('Question 5'));
    await wrong(tester);
    expect(find.textContaining("C'était ta dernière vie."), findsOneWidget);
    await goOn(tester, find.byType(ChallengeEndPage));
    await pumpUntilFound(tester, find.text('NOUVEAU RECORD'));
    await expectScore(tester, '2');
    expect(find.text('Tes 3 erreurs, ajoutées à ta révision'), findsOneWidget);

    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('defi-home')),
      until: find.text('Ton record : 2').hitTestable(),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the sheet: the score counts', (tester) async {
    await create(tester);
    size(tester, const Size(390, 844));
    await play(tester);
    await right(tester);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('quiz-close')),
      until: find.text('Arrêter le défi ?'),
    );
    expect(find.text('Ton score : 1 bonne réponse'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('defi-stop')),
      until: find.text('NOUVEAU RECORD'),
    );
    final records = await tester.runAsync(h.challenge.load.call);
    expect(records!.records, {ChallengeMode.lives: 1});
  });

  group('timer', () {
    Future<void> timed(WidgetTester tester) async {
      await create(tester);
      size(tester, const Size(390, 844));
      h.settings.value = h.settings.value.copyWith(challengeTimer: true);
      await play(tester);
      expect(find.text('15 s'), findsOneWidget);
    }

    testWidgets('running out costs a life, and waits for « Continuer »', (
      tester,
    ) async {
      await timed(tester);
      h.now = h.now.add(const Duration(seconds: 6));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('9 s'), findsOneWidget);
      h.now = h.now.add(const Duration(seconds: 10));
      await pumpUntilFound(tester, find.text('Temps écoulé !'));
      h.now = h.now.add(const Duration(minutes: 1));
      await tester.pump(const Duration(seconds: 2));
      expect(state(tester).session.answers, hasLength(1));
      await goOn(tester, find.text('Question 2'));
      expect(find.text('15 s'), findsOneWidget);

      // The arrival of the question is not taken from its time.
      h.now = h.now.add(const Duration(seconds: 15));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('1 s'), findsOneWidget);
      h.now = h.now.add(QuizMotion.turn);
      await pumpUntilFound(tester, find.text('Temps écoulé !'));
    });

    testWidgets('goes on while the app is away', (tester) async {
      await timed(tester);
      await _leave(tester);
      h.now = h.now.add(const Duration(seconds: 40));
      await _comeBack(tester);
      await pumpUntilFound(tester, find.text('Temps écoulé !'));
    });
  });

  testWidgets('without the timer, a short absence changes nothing; more than '
      'five minutes ends the game', (tester) async {
    await create(tester);
    size(tester, const Size(390, 844));
    await play(tester);
    await right(tester);
    await _leave(tester);
    h.now = h.now.add(const Duration(minutes: 4));
    await _comeBack(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Question 2'), findsOneWidget);
    h.now = h.now.add(const Duration(seconds: 7));
    await right(tester);
    expect(state(tester).session.answers.last.durationMs, 7000);
    await _leave(tester);
    h.now = h.now.add(const Duration(minutes: 5, seconds: 1));
    await _comeBack(tester);
    await pumpUntilFound(tester, find.text('NOUVEAU RECORD'));
    await expectScore(tester, '2');
  });

  testWidgets('the home ends a game left by a closed app', (tester) async {
    await create(tester);
    size(tester, const Size(390, 1600));
    await tester.runAsync(() async {
      final session = await h.challenge.start(
        mode: ChallengeMode.lives,
        theme: QuestionTheme.mixed,
        timer: false,
      );
      await h.answer(session, correct: true);
    });
    await open(tester, QuizHomePage(services: h.services));
    await pumpUntilFound(tester, find.text('Ton record : 1'));
  });

  testWidgets('the timer is the same setting on both pages, absent while the '
      'game is closed', (tester) async {
    await create(tester);
    size(tester, const Size(390, 1600));
    await open(tester, QuizSettingsPage(services: h.services));
    final setting = find.byKey(const ValueKey('setting-challenge-timer'));
    await pumpUntilFound(tester, setting);
    await tester.tap(
      find.descendant(of: setting, matching: find.byType(Switch)),
    );
    await tester.pump();
    expect(h.settings.value.challengeTimer, isTrue);
    await tester.pumpWidget(const SizedBox());
    await open(tester, ChallengePage(services: h.services));
    await pumpUntilFound(tester, find.text('Temps écoulé : une vie en moins'));
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('fits 320 × 640, text ×$scale', (tester) async {
      await create(tester);
      size(tester, const Size(320, 640));
      h.settings.value = h.settings.value.copyWith(challengeTimer: true);
      await play(tester, scale: scale);
      expect(tester.takeException(), isNull);
      await right(tester);
      for (var i = 0; i < 3; i++) {
        await wrong(tester);
        expect(tester.takeException(), isNull);
        await goOn(
          tester,
          i < 2
              ? find.text('Question ${i + 3}')
              : find.byKey(const ValueKey('defi-score')),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('answers show the Arabic names for a general question, never '
      'for a fact of a surah, where they would be the answer', (tester) async {
    await create(tester);
    final (names, catalog) = (await tester.runAsync(
      () async =>
          ((await h.challenge.load())!.names, (await h.surahFacts.catalog())!),
    ))!;
    final surahs = {for (final e in names.entries) e.value: e.key};
    final random = Random(1);
    final basmala = generalSurahItem(
      catalog.general.firstWhere((f) => f.id == 'sourates-basmala-v1'),
      random: random,
    );
    expect(
      {
        for (var i = 0; i < 3; i++)
          basmala.choices[i].text: challengeChoiceSurah(basmala, i, surahs),
      },
      {'Al-Anfal': 8, 'Al-Fatiha': 1, 'At-Tawba': 9},
    );
    for (var surah = 1; surah <= 114; surah++) {
      for (final kind in catalog.kindsOf(surah)) {
        for (final question in catalog.questionsOf(surah, kind)) {
          final item = surahItem(question, random: random);
          for (var i = 0; i < 3; i++) {
            expect(challengeChoiceSurah(item, i, surahs), isNull);
          }
        }
      }
    }
  });
}

Future<void> _leave(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pump();
}

Future<void> _comeBack(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pump();
}
