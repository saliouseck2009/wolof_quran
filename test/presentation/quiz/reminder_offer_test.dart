import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/presentation/views/quiz/manche_bilan_page.dart';
import 'package:wolof_quran/presentation/views/quiz/reminder_sheet.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  late QuizGameHarness h;

  Future<void> openBilan(WidgetTester tester) async {
    late QuizSession done;
    await tester.runAsync(() async {
      h = await QuizGameHarness.create();
      done = await h.startManche('m-adam-1');
      while (done.current != null) {
        done = (await h.answer(done, correct: true)).session;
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
    await pumpUntilFound(tester, find.text('À quel moment de la journée ?'));
  }

  testWidgets('FunRappel after the first round: choose « Le soir », activate', (
    tester,
  ) async {
    await openBilan(tester);

    expect(
      find.text('Belle première manche ! Veux-tu un rappel demain ?'),
      findsOneWidget,
    );
    expect(find.text('vers 6 h 30'), findsOneWidget);
    expect(find.text('vers 20 h 30'), findsOneWidget);
    expect(find.text('Ta question du jour est prête'), findsOneWidget);
    expect(h.settings.value.reminderOffered, isTrue);

    await tester.ensureVisible(find.byKey(const ValueKey('moment-soir')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('moment-soir')));
    await tester.pump();
    expect(find.text('Avant de dormir, ta question du jour'), findsOneWidget);

    await tester.ensureVisible(find.text('Activer le rappel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activer le rappel'));
    for (var i = 0; i < 1000 && h.reminders.scheduled.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(find.text('À quel moment de la journée ?'), findsNothing);

    expect(h.settings.value.reminderEnabled, isTrue);
    expect(h.settings.value.reminderMoment, ReminderMoment.soir);
    expect(h.reminders.scheduled, isNotEmpty);
    expect(h.reminders.scheduled.first.at.hour, 20);
  });

  testWidgets('another time: chosen on the clock, then taken back', (
    tester,
  ) async {
    await openBilan(tester);
    final free = find.byKey(const ValueKey('moment-libre'));
    Future<void> choose() async {
      await tester.ensureVisible(free);
      await tester.pumpAndSettle();
      await tester.tap(free);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '21');
      await tester.enterText(find.byType(TextField).last, '15');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    await choose();
    expect(find.text('vers 21 h 15'), findsOneWidget);
    expect(find.text('Avant de dormir, ta question du jour'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('moment-midi')));
    await tester.tap(find.byKey(const ValueKey('moment-midi')));
    await tester.pumpAndSettle();
    expect(find.text('vers 21 h 15'), findsNothing);

    await choose();
    await tester.ensureVisible(find.text('Activer le rappel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activer le rappel'));
    for (var i = 0; i < 1000 && h.reminders.scheduled.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(h.settings.value.reminderMinutes, 21 * 60 + 15);
    expect(h.reminders.scheduled.first.at.hour, 21);
    expect(h.reminders.scheduled.first.at.minute, 15);
  });

  testWidgets(
    'permission refused: the reminder stays off, the sheet says why',
    (tester) async {
      late ReminderSheet sheet;
      await tester.runAsync(() async {
        h = await QuizGameHarness.create();
        final services = h.services;
        sheet = ReminderSheet(
          services: services,
          texts: await services.textsRepository.texts(),
          rules: await services.rules.rules(),
          initial: await services.settings.settings(),
          day: await services.syncReminder.day(h.clock.today()),
          offer: true,
        );
      });
      addTearDown(() => tester.runAsync(h.dispose));
      h.reminders.permission = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: sheet)),
        ),
      );

      await tester.ensureVisible(find.text('Activer le rappel'));
      await tester.tap(find.text('Activer le rappel'));
      await pumpUntilFound(
        tester,
        find.byKey(const ValueKey('reminder-refused')),
      );

      expect(h.settings.value.reminderEnabled, isFalse);
      expect(h.reminders.scheduled, isEmpty);
    },
  );
}
