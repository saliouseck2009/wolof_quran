import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/medal_usecases.dart';
import 'package:wolof_quran/presentation/views/quiz/manche_bilan_page.dart';
import 'package:wolof_quran/presentation/views/quiz/medal_pages.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  late QuizGameHarness h;

  setUpAll(() => initializeDateFormatting('fr'));

  Future<QuizSession> finish(String mancheId) async {
    var game = await h.startManche(mancheId);
    while (game.current != null) {
      game = (await h.answer(game, correct: true)).session;
    }
    return game;
  }

  group('medals', () {
    setUp(() async => h = await QuizGameHarness.create());
    tearDown(() => h.dispose());

    test('earned only after the last round, dated, new once', () async {
      await finish('m-musa-1');
      await finish('m-musa-2');
      var musa = await h.services.medals.medal('musa');
      expect(musa.state, MedalState.inProgress);
      expect(musa.earnedAt, isNull);

      h.nextDay();
      await finish('m-musa-3');
      musa = await h.services.medals.medal('musa');
      expect(musa.earned, isTrue);
      expect(musa.earnedAt?.toLocal().day, 15);
      expect(musa.stars, 9);
      expect(musa.foundAlone, 13);
      expect(musa.isNew, isTrue);

      await h.services.medals.markSeen('musa');
      expect((await h.services.medals.medal('musa')).isNew, isFalse);
      expect(
        (await h.services.medals())
            .where((m) => m.earned)
            .map((m) => m.recit.id),
        ['musa'],
      );
    });

    test('a reset takes the medals back', () async {
      await finish('m-adam-1');
      await h.services.resetQuiz();
      expect((await h.services.medals.medal('adam')).earned, isFalse);
    });
  });

  testWidgets('FunBilanFin → FunMedUnlock → FunMedailles → FunMedaille → '
      'FunMedShare', (tester) async {
    late QuizSession done;
    await tester.runAsync(() async {
      h = await QuizGameHarness.create();
      h.settings.value = const QuizSettings(reminderOffered: true);
      done = await finish('m-adam-1');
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
                      MancheBilanPage.routeName,
                      arguments: MancheBilanArguments(done),
                    ),
                    child: const Text('open'),
                  ),
                ),
              )
            : quizTestRoutes(settings, services),
      ),
    );
    await tester.tap(find.text('open'));
    await pumpUntilFound(tester, find.text('Recevoir ma médaille'));
    expect(find.text('Médaille d’Adam · 1 manche sur 1'), findsOneWidget);

    await tapAndSettle(
      tester,
      find.text('Recevoir ma médaille'),
      until: find.text('NOUVELLE MÉDAILLE'),
    );
    expect(find.text('Adam'), findsOneWidget);
    expect(find.text('1 sur 18'), findsOneWidget);
    expect(
      find.text('Tu as terminé toutes les manches du récit d’Adam.'),
      findsOneWidget,
    );
    expect(h.settings.value.medalsSeen, {'adam'});

    await tapAndSettle(
      tester,
      find.text('Voir mes médailles'),
      until: find.text('Mes médailles'),
    );
    expect(find.text('une médaille par récit terminé'), findsOneWidget);

    await tapAndSettle(
      tester,
      find.text('Adam'),
      until: find.text('Rejouer le récit'),
    );
    expect(find.text('Sauvegarder ma progression'), findsOneWidget);
    expect(find.textContaining('OBTENUE LE'), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('2 · 7'), findsOneWidget);

    await tapAndSettle(
      tester,
      find.text('Partager ma médaille'),
      until: find.text('Partager ta médaille'),
    );
    expect(find.byType(MedalShareImage), findsOneWidget);
    expect(find.text('J’AI DÉBLOQUÉ LA MÉDAILLE'), findsOneWidget);
    expect(find.text('Récit terminé · 1 médaille sur 18'), findsOneWidget);
    expect(find.text('Enregistrer dans la galerie'), findsNothing);
    expect(
      tester.getSize(find.byType(MedalShareImage)).aspectRatio,
      closeTo(9 / 16, 0.001),
    );
  });

  test('the share message carries both store links', () async {
    final local = await QuizGameHarness.create();
    try {
      final texts = await local.services.textsRepository.texts();
      final message = texts.get('partage', 'message_recit', {
        'prophete': 'Adam',
      });
      expect(message, contains('play.google.com'));
      expect(message, contains('apps.apple.com'));
      expect(message, contains('médaille d’Adam'));
    } finally {
      await local.dispose();
    }
  });
}
