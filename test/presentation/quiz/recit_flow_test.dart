import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/presentation/views/quiz/recit_page.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';
import '../../support/quiz/sound_log.dart';

void main() {
  late QuizGameHarness h;

  Future<void> openMusa(
    WidgetTester tester, {
    List<String> finishedBefore = const [],
  }) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create();
      for (final mancheId in finishedBefore) {
        var session = await h.startManche(mancheId);
        while (session.current != null) {
          session = (await h.answer(session, correct: true)).session;
        }
      }
    });
    addTearDown(() => tester.runAsync(h.dispose));
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = h.services;
    await tester.pumpWidget(
      MaterialApp(
        initialRoute: '/start',
        onGenerateRoute: (settings) => settings.name == '/start'
            ? MaterialPageRoute(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.of(context).pushNamed(
                      RecitPage.routeName,
                      arguments: const RecitArguments('musa'),
                    ),
                    child: const Text('open'),
                  ),
                ),
              )
            : quizTestRoutes(settings, services),
      ),
    );
    await tester.tap(find.text('open'));
    await pumpUntilFound(tester, find.text('Musa'));
  }

  /// Taps the right answer of the question on screen.
  Future<void> answerRight(WidgetTester tester) async {
    final session = await tester.runAsync(
      () => h.progress.inProgress(QuizSessionKind.manche, _current),
    );
    final item = session!.items[session.current!.itemIndex];
    await tapAndSettle(
      tester,
      find.text(item.correctChoice.text),
      until: find.text('Continuer'),
    );
  }

  testWidgets('FunRecitNew, a paused round resumed at question 2, FunBilan', (
    tester,
  ) async {
    await openMusa(tester);

    // Never played: FunRecitNew.
    expect(
      find.text('Pas encore commencé · 9 étoiles à gagner'),
      findsOneWidget,
    );
    expect(find.text('Après la manche 1'), findsOneWidget);
    expect(find.text('Après la manche 2'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('surah-28')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('28 · Al Qasas'), findsOneWidget);

    _current = 'm-musa-1';
    await tapAndSettle(
      tester,
      find.text('Commencer le récit'),
      until: find.text('RÉCIT DE MUSA · 1/4'),
    );
    await answerRight(tester);
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
    expect(find.text('RÉCIT DE MUSA · 2/4'), findsOneWidget);

    // Pause: FunQuitManche.
    await tester.tap(find.byKey(const ValueKey('quiz-close')));
    await tester.pumpAndSettle();
    expect(find.text('Faire une pause ?'), findsOneWidget);
    expect(find.text('1 bonne(s) réponse(s) gardée(s)'), findsOneWidget);
    expect(find.text('Tu reprendras à la question 2 sur 4'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.text("Arrêter pour l'instant"),
      until: find.text('Jouer la manche 1'),
    );
    expect(find.text('Pas encore commencé · 9 étoiles à gagner'), findsNothing);

    // Back to the round: question 2.
    await tapAndSettle(
      tester,
      find.text('Jouer la manche 1'),
      until: find.text('RÉCIT DE MUSA · 2/4'),
    );
    for (var q = 2; q <= 4; q++) {
      await answerRight(tester);
      await tester.tap(find.text('Continuer'));
      await pumpUntilFound(
        tester,
        q < 4
            ? find.text('RÉCIT DE MUSA · ${q + 1}/4')
            : find.text('Manche réussie !'),
      );
    }

    // FunBilan.
    await pumpUntilFound(
      tester,
      find.text('Médaille de Musa · 1 manche sur 3'),
    );
    expect(find.text('RÉCIT DE MUSA · MANCHE 1'), findsOneWidget);
    await pumpUntilFound(tester, find.text('4')); // trouvées seul
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
    expect(find.text('Manche 2 : Musa face à Pharaon'), findsOneWidget);

    // Back to the story: round 1 has its stars, round 2 is next.
    await tapAndSettle(
      tester,
      find.text('Retour au quiz'),
      until: find.text('Jouer la manche 2'),
    );
    await tester.scrollUntilVisible(
      find.text('1 manche(s) sur 3 · 3 étoile(s) sur 9'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('1 manche(s) sur 3 · 3 étoile(s) sur 9'), findsOneWidget);
    expect(find.text('Après la manche 2'), findsOneWidget);
  });

  testWidgets(
    'FunBilanFin after the last round, with « Recevoir ma médaille »',
    (tester) async {
      await openMusa(tester, finishedBefore: ['m-musa-1', 'm-musa-2']);
      _current = 'm-musa-3';

      await tapAndSettle(
        tester,
        find.text('Jouer la manche 3'),
        until: find.text('RÉCIT DE MUSA · 1/4'),
      );
      for (var q = 1; q <= 4; q++) {
        await answerRight(tester);
        await tester.tap(find.text('Continuer'));
        await pumpUntilFound(
          tester,
          q < 4
              ? find.text('RÉCIT DE MUSA · ${q + 1}/4')
              : find.text('Récit terminé !'),
        );
      }
      await pumpUntilFound(
        tester,
        find.text('Médaille de Musa · 3 manches sur 3'),
      );

      expect(find.text('RÉCIT DE MUSA · MANCHE 3 SUR 3'), findsOneWidget);
      expect(
        find.text(
          'Tu connais tout le récit de Musa. Une nouvelle médaille t\'attend !',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('next-manche')), findsNothing);
      expect(find.text('Recevoir ma médaille'), findsOneWidget);
      expect(find.text('Retour au quiz'), findsOneWidget);
    },
  );

  /// The last round of Musa, then its medal, closed at once.
  Future<void> winMedal(WidgetTester tester) async {
    _current = 'm-musa-3';
    await tapAndSettle(
      tester,
      find.text('Jouer la manche 3'),
      until: find.text('RÉCIT DE MUSA · 1/4'),
    );
    for (var q = 1; q <= 4; q++) {
      await answerRight(tester);
      await tester.tap(find.text('Continuer'));
      await pumpUntilFound(
        tester,
        q < 4
            ? find.text('RÉCIT DE MUSA · ${q + 1}/4')
            : find.text('Récit terminé !'),
      );
    }
    await tapAndSettle(
      tester,
      find.text('Recevoir ma médaille'),
      until: find.text('Voir mes médailles'),
    );
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
  }

  testWidgets(
    '« Sons » on: each answer, then the medal until its page closes',
    (tester) async {
      final log = logQuizSounds();
      await openMusa(tester, finishedBefore: ['m-musa-1', 'm-musa-2']);
      h.settings.value = const QuizSettings(sounds: true);
      await winMedal(tester);
      expect(log, ['right', 'right', 'right', 'right', 'medal', 'stop']);
    },
  );

  testWidgets('a quiz never touched in its settings makes no sound', (
    tester,
  ) async {
    final log = logQuizSounds();
    await openMusa(tester, finishedBefore: ['m-musa-1', 'm-musa-2']);
    await winMedal(tester);
    expect(log, isEmpty);
  });
}

/// The round being played, for `answerRight`.
String _current = '';
