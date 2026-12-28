import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/services/verse_completion.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_listening_local_data_source.dart';
import 'package:wolof_quran/data/repositories/quiz/epreuve_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/listening_passage.dart';
import 'package:wolof_quran/domain/usecases/quiz/after_listening_usecases.dart';
import 'package:wolof_quran/presentation/views/quiz/after_listening_pages.dart';
import 'package:wolof_quran/presentation/views/quiz/after_listening_services.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_services.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  late QuizGameHarness harness;
  late AfterListeningServices services;
  late QuizServices quiz;
  final resumed = <ListeningPassage>[];

  Future<void> setUpServices(WidgetTester tester) async {
    resumed.clear();
    AfterListeningCard.dismissed.clear();
    await tester.runAsync(() async {
      harness = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'epreuve'],
      );
      quiz = harness.services;
      final passages = QuizListeningLocalDataSource(harness.database.db);
      final epreuve = EpreuveRepositoryImpl(harness.dist.store);
      final tracker = AfterListeningTracker(
        passages: passages,
        epreuve: epreuve,
        rules: harness.rules,
        clock: harness.clock,
        isEnabled: () async => true,
        random: Random(3),
      );
      services = AfterListeningServices(
        tracker: tracker,
        passages: passages,
        start: StartAfterListeningUseCase(
          passages: passages,
          epreuve: epreuve,
          rules: harness.rules,
          texts: quiz.textsRepository,
          progress: harness.progress,
          clock: harness.clock,
          random: Random(4),
        ),
        complete: CompleteAfterListeningUseCase(
          passages: passages,
          clock: harness.clock,
          tracker: tracker,
        ),
        resumeTafsir: (passage) async {
          resumed.add(passage);
          return true;
        },
      );
      // Verses 9 to 13 of Al-Kahf heard to their end.
      for (var ayah = 9; ayah <= 13; ayah++) {
        await tracker.onVerse(
          VerseCompletedEvent(
            surah: 18,
            ayah: ayah,
            reciterId: 'imam',
            playbackRevision: 1,
          ),
        );
      }
    });
    addTearDown(() => tester.runAsync(harness.dispose));
  }

  Route<dynamic> routes(RouteSettings settings) => switch (settings.name) {
    AfterListeningPage.routeName => MaterialPageRoute<void>(
      builder: (_) => AfterListeningPage(
        passageId: settings.arguments! as String,
        services: services,
        quiz: quiz,
      ),
      settings: settings,
    ),
    AfterListeningEndPage.routeName => MaterialPageRoute<void>(
      builder: (_) => AfterListeningEndPage(
        arguments: settings.arguments! as AfterListeningEndArguments,
        services: services,
        quiz: quiz,
      ),
      settings: settings,
    ),
    _ => quizTestRoutes(settings, quiz),
  };

  testWidgets('the card, two questions, then the tafsir resumes after the '
      'passage', (tester) async {
    await setUpServices(tester);
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: routes,
        home: Scaffold(
          body: Column(
            children: [
              const Text('Lecteur'),
              const Spacer(),
              AfterListeningCard(surah: 18, services: services, quiz: quiz),
            ],
          ),
        ),
      ),
    );
    await pumpUntilFound(
      tester,
      find.text("Qu'as-tu retenu des versets 9 à 13 ?"),
    );
    expect(find.text("APRÈS L'ÉCOUTE · 2 QUESTIONS"), findsOneWidget);

    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('after-listening-answer')),
      until: find.textContaining('VERSETS 9 À 13'),
    );
    expect(find.text('Réécouter le verset 9 en wolof'), findsNothing);
    for (var question = 0; question < 2; question++) {
      final answer = find.byKey(const ValueKey('answer-0'));
      await tester.ensureVisible(answer);
      await tester.tap(answer);
      await pumpUntilFound(tester, find.text('Continuer'));
      await tapAndSettle(
        tester,
        find.text('Continuer'),
        until: question == 0
            ? findStep(2, 2)
            : find.byKey(const ValueKey('after-listening-score')),
      );
    }
    expect(find.textContaining('versets 9 à 13 de la sourate'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('after-listening-resume')),
      until: find.text('Lecteur').hitTestable(),
    );
    expect(resumed.single.nextAyah, 14);
    final stored = await tester.runAsync(
      () => services.passages.passage(resumed.single.id),
    );
    expect(stored!.status, ListeningPassageStatus.completed);
    expect(services.tracker.currentPending, isNull);
    await tester.pump();
    expect(find.byKey(const ValueKey('after-listening-card')), findsNothing);
  });

  testWidgets('« Plus tard » hides the card, the home tile keeps it', (
    tester,
  ) async {
    await setUpServices(tester);
    final texts = await tester.runAsync(quiz.textsRepository.texts);
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              AfterListeningTile(
                texts: texts!,
                services: services,
                open: (route, [arguments]) async => opened.add(route),
              ),
              AfterListeningCard(surah: 18, services: services, quiz: quiz),
            ],
          ),
        ),
      ),
    );
    await pumpUntilFound(
      tester,
      find.byKey(const ValueKey('after-listening-later')),
    );
    await tester.tap(find.byKey(const ValueKey('after-listening-later')));
    await tester.pump();
    expect(find.byKey(const ValueKey('after-listening-card')), findsNothing);
    expect(find.textContaining('Versets 9 à 13 · '), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-after-listening')));
    expect(opened, [AfterListeningPage.routeName]);
  });

  testWidgets('while another surah plays, the card waits for its own', (
    tester,
  ) async {
    await setUpServices(tester);
    Future<void> playing(int surah) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AfterListeningCard(
            surah: surah,
            services: services,
            quiz: quiz,
          ),
        ),
      ),
    );
    final card = find.byKey(const ValueKey('after-listening-card'));
    await playing(18);
    await pumpUntilFound(tester, card);
    await playing(19);
    await tester.pump();
    expect(card, findsNothing);
    expect(services.tracker.currentPending, isNotNull);
    await playing(18);
    await pumpUntilFound(tester, card);
  });

  testWidgets('recette D3: card, questions and end fit 320 wide with a '
      'doubled font', (tester) async {
    await setUpServices(tester);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final texts = await tester.runAsync(quiz.textsRepository.texts);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(2),
        ),
        child: MaterialApp(
          onGenerateRoute: routes,
          home: Scaffold(
            body: ListView(
              children: [
                const Text('Lecteur'),
                AfterListeningTile(
                  texts: texts!,
                  services: services,
                  open: (route, [arguments]) async {},
                ),
                AfterListeningCard(surah: 18, services: services, quiz: quiz),
              ],
            ),
          ),
        ),
      ),
    );
    final answerCard = find.byKey(const ValueKey('after-listening-answer'));
    await pumpUntilFound(tester, answerCard);
    await tester.ensureVisible(answerCard);
    await tester.pumpAndSettle();
    await tapAndSettle(
      tester,
      answerCard,
      until: find.textContaining('VERSETS 9 À 13'),
    );
    for (var question = 0; question < 2; question++) {
      final answer = find.byKey(const ValueKey('answer-0'));
      await tester.ensureVisible(answer);
      await tester.pumpAndSettle();
      // A choice can be a whole Arabic verse, taller than the screen.
      await tester.tapAt(
        tester.getRect(answer).topCenter + const Offset(0, 24),
      );
      await pumpUntilFound(tester, find.text('Continuer'));
      await tester.ensureVisible(find.text('Continuer'));
      await tester.pumpAndSettle();
      await tapAndSettle(
        tester,
        find.text('Continuer'),
        until: question == 0
            ? findStep(2, 2)
            : find.byType(AfterListeningEndPage),
      );
    }
    await pumpUntilFound(tester, find.text("Reprendre l'écoute au verset 14"));
    // The end page scrolls its score and verses to the last line.
    await tester.drag(
      find
          .descendant(
            of: find.byType(AfterListeningEndPage),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, -3000),
    );
    await tester.pump(const Duration(milliseconds: 500));
    // Overflows are reported by the framework and fail the test.
  });
}
