import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/presentation/views/quiz/manche_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_settings_page.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  late QuizGameHarness h;

  Future<void> openSettings(
    WidgetTester tester, {
    Future<void> Function()? before,
  }) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create();
      await before?.call();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    tester.view.physicalSize = const Size(390, 900);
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
                    onPressed: () => Navigator.of(
                      context,
                    ).pushNamed(QuizSettingsPage.routeName),
                    child: const Text('open'),
                  ),
                ),
              )
            : quizTestRoutes(settings, services),
      ),
    );
    await tester.tap(find.text('open'));
    await pumpUntilFound(tester, find.text('Réglages du quiz'));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('FunReglages: groups of the 1.5.0, switches saved', (
    tester,
  ) async {
    await openSettings(tester);

    expect(find.text('RAPPEL'), findsOneWidget);
    expect(find.text('PENDANT LE JEU'), findsOneWidget);
    expect(find.text('MA PROGRESSION'), findsOneWidget);
    expect(find.text('Après Fajr · 6 h 30'), findsOneWidget);
    expect(find.textContaining('Récitation'), findsNothing);
    expect(find.text('Chrono dans le Défi'), findsNothing);
    expect(find.text('Sons'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('setting-helps')),
        matching: find.byType(Switch),
      ),
    );
    await settle(tester);
    expect(h.settings.value.helps, isFalse);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('setting-reminder')),
        matching: find.byType(Switch),
      ),
    );
    for (var i = 0; i < 600 && h.reminders.scheduled.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(h.settings.value.reminderEnabled, isTrue);
    expect(h.reminders.scheduled, isNotEmpty);
  });

  testWidgets('FunReset erases the quiz only: days of practice and the app '
      'stay', (tester) async {
    await openSettings(
      tester,
      before: () async {
        var game = await h.startManche('m-adam-1');
        while (game.current != null) {
          game = (await h.answer(game, correct: false)).session;
        }
        h.settings.value = const QuizSettings(
          reminderOffered: true,
          medalsSeen: {'adam'},
          vibrations: false,
        );
        await h.database.db.insert('bookmarks', {
          'surah_number': 1,
          'verse_number': 1,
          'surah_name': 'Al Fatiha',
          'arabic_text': 'x',
          'translation': 'y',
          'translation_source': 'z',
          'created_at': 1,
        });
      },
    );

    await tester.tap(find.byKey(const ValueKey('setting-reset')));
    await pumpUntilFound(tester, find.text('Tout recommencer ?'));
    expect(find.text('1 médaille de récit'), findsOneWidget);
    expect(find.text('1 étoile gagnée'), findsOneWidget);
    expect(find.text('Tes questions à revoir'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('reset-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reset-confirm')));
    await pumpUntilFound(tester, find.text('open'));
    await settle(tester);

    final progress = h.progress;
    expect(await tester.runAsync(progress.mancheResults), isEmpty);
    expect(await tester.runAsync(progress.answeredKnowledgeKeys), isEmpty);
    expect(await tester.runAsync(() => progress.answersOn(h.clock.today())), 6);
    expect(
      await tester.runAsync(() => h.database.db.query('bookmarks')),
      hasLength(1),
    );
    expect(h.settings.value.reminderOffered, isFalse);
    expect(h.settings.value.medalsSeen, isEmpty);
    expect(h.settings.value.vibrations, isFalse, reason: 'settings stay');
  });

  testWidgets('helps switched off: no « Un coup de pouce ? » in a round', (
    tester,
  ) async {
    await tester.runAsync(() async => h = await QuizGameHarness.create());
    addTearDown(() => tester.runAsync(h.dispose));
    h.settings.value = const QuizSettings(helps: false);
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
                      MancheGamePage.routeName,
                      arguments: const MancheArguments('m-musa-1'),
                    ),
                    child: const Text('open'),
                  ),
                ),
              )
            : quizTestRoutes(settings, services),
      ),
    );
    await tester.tap(find.text('open'));
    await pumpUntilFound(tester, find.text('RÉCIT DE MUSA · 1/4'));

    expect(find.text('Un coup de pouce ?'), findsNothing);
    expect(find.text('Retirer une réponse'), findsNothing);
  });
}
