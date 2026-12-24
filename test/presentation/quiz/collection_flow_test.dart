import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_facts_catalog.dart';
import 'package:wolof_quran/domain/usecases/quiz/collection_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/numbers_usecases.dart';
import 'package:wolof_quran/presentation/views/quiz/collection_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_question_view.dart';
import 'package:wolof_quran/presentation/widgets/quiz/number_keypad.dart';

import '../../support/quiz/numbers_play.dart';
import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late QuizGameHarness h;

  Future<void> open(
    WidgetTester tester,
    Widget Function() page, {
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: page(),
        onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
      ),
    );
  }

  Future<void> create(WidgetTester tester) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates'],
      );
      await h.services.resources();
      await h.collection();
    });
    addTearDown(() => tester.runAsync(h.dispose));
  }

  /// Lets a write started by the page end: its transaction needs the test
  /// to pump, and holds every other access to the database.
  Future<void> written(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 5));
    }
  }

  Finder byKey(String key) => find.byKey(ValueKey(key));

  final question = byKey('answer-0');

  void narrow(WidgetTester tester) {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('empty collection: how to win a surah, 114 cells of at least '
      '44 points', (tester) async {
    await create(tester);
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(tester, () => CollectionPage(services: h.services));
    await pumpUntilFound(tester, find.text('Ta collection est vide'));
    expect(find.text('Comment gagner une sourate ?'), findsOneWidget);
    expect(find.text('Apprendre · Sourates 1 à 6'), findsOneWidget);
    for (final surah in [1, 67, 114]) {
      final cell = find.byKey(ValueKey('surah-$surah'));
      expect(cell, findsOneWidget);
      expect(tester.getSize(cell).shortestSide, greaterThanOrEqualTo(44));
      expect(
        tester
            .getSemantics(cell)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
    }
  });

  testWidgets('filters show the right surahs', (tester) async {
    await create(tester);
    await tester.runAsync(() => h.discoverNumbers(const NumberGroup(67, 72)));
    await open(tester, () => CollectionPage(services: h.services));
    await pumpUntilFound(tester, find.text('En cours'));
    await tester.tap(find.text('En cours').first);
    await tester.pump();
    expect(find.byKey(const ValueKey('surah-67')), findsOneWidget);
    expect(find.byKey(const ValueKey('surah-1')), findsNothing);
    await tester.tap(find.text('Juz ‘Amma'));
    await tester.pump();
    expect(find.byKey(const ValueKey('surah-78')), findsOneWidget);
    expect(find.byKey(const ValueKey('surah-67')), findsNothing);
  });

  testWidgets('a group is read, learned, then typed the next day: its surahs '
      'join the collection', (tester) async {
    await create(tester);
    await open(tester, () => CollectionPage(services: h.services));
    final next = byKey('collection-next');
    await pumpUntilFound(tester, next);
    await tapAndSettle(tester, next, until: byKey('numbers-ready'));
    expect(find.text('Sourates 1 à 6'), findsOneWidget);
    expect(find.text('Al-Fatiha'), findsOneWidget);
    await tapAndSettle(tester, byKey('numbers-ready'), until: question);
    expect(find.text('0 numéro su sur 6'), findsOneWidget);

    Future<QuizSession> running(QuizSessionKind kind, String ref) async =>
        (await tester.runAsync(() => h.progress.inProgress(kind, ref)))!;
    for (var i = 0; i < 12; i++) {
      await written(tester);
      final session = await running(
        QuizSessionKind.masteryPractice,
        'numero:1-6',
      );
      final item = session.items[session.current!.itemIndex];
      await tapAndSettle(
        tester,
        byKey('answer-${item.correctIndex}'),
        until: byKey('mastery-continue'),
      );
      expect(byKey('number-${item.link.surah}'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapAndSettle(
        tester,
        byKey('mastery-continue'),
        until: i < 11 ? question : byKey('mastery-back'),
      );
    }
    expect(find.text('Sourates 1 à 6 apprises !'), findsOneWidget);
    expect(find.text('6 numéros sus sur 114'), findsOneWidget);
    await tapAndSettle(
      tester,
      byKey('mastery-back'),
      until: find.text('Apprendre · Sourates 7 à 12'),
    );
    expect(byKey('collection-message-confirm'), findsNothing);

    h.nextDay();
    await open(
      tester,
      () => CollectionPage(key: const ValueKey('later'), services: h.services),
    );
    await pumpUntilFound(tester, byKey('collection-message-confirm'));
    expect(find.text('6 numéros à confirmer aujourd\'hui'), findsOneWidget);
    await tapAndSettle(tester, next, until: byKey('digit-1'));
    for (var i = 0; i < 6; i++) {
      await written(tester);
      final session = await running(
        QuizSessionKind.masteryConfirmation,
        'numero',
      );
      final surah = session.items[session.current!.itemIndex].link.surah;
      // The third one is wrong: another number of the 114.
      final typed = i == 2 ? 100 + surah : surah;
      for (final digit in '$typed'.split('')) {
        await tester.tap(byKey('digit-$digit'));
        await tester.pump();
      }
      expect(
        find.descendant(
          of: byKey('number-typed'),
          matching: find.text('$typed'),
        ),
        findsOneWidget,
      );
      await tapAndSettle(
        tester,
        byKey('digit-submit'),
        until: byKey('mastery-continue'),
      );
      expect(byKey('number-$surah'), findsOneWidget);
      expect(byKey('quiz-report'), findsOneWidget);
      expect(byKey('number-${100 + surah}'), i == 2 ? findsOne : findsNothing);
      expect(
        find.text(i == 2 ? 'Pas cette fois' : 'Bonne réponse !'),
        findsOneWidget,
      );
      await tapAndSettle(
        tester,
        byKey('mastery-continue'),
        until: i < 5 ? byKey('digit-1') : byKey('mastery-back'),
      );
    }
    expect(find.text('5 sourates de plus !'), findsOneWidget);
    expect(find.byType(SurahCell), findsNWidgets(5));
    expect(find.text('À réapprendre'), findsOneWidget);
    await tapAndSettle(
      tester,
      byKey('mastery-back'),
      until: find.text('5 sourates complétées'),
    );
  });

  testWidgets('the keypad: only from 1 to 114, erased digit by digit', (
    tester,
  ) async {
    final typed = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NumberKeypad(
            max: 114,
            hint: 'Tape le numéro',
            eraseLabel: 'Effacer',
            submitLabel: 'Valider',
            onSubmit: typed.add,
          ),
        ),
      ),
    );
    Future<void> tap(String key) async {
      await tester.tap(byKey('digit-$key'));
      await tester.pump();
    }

    String shown() => tester
        .widget<Text>(
          find.descendant(
            of: byKey('number-typed'),
            matching: find.byType(Text),
          ),
        )
        .data!;

    // Nothing typed: nothing to send, and no number starts with 0.
    await tap('submit');
    await tap('0');
    await tap('erase');
    expect(shown(), 'Tape le numéro');
    expect(typed, isEmpty);
    for (final digit in ['1', '1', '5']) {
      await tap(digit);
    }
    expect(shown(), '11');
    await tap('4');
    expect(shown(), '114');
    await tap('0');
    expect(shown(), '114');
    await tap('erase');
    await tap('0');
    expect(shown(), '110');
    await tap('submit');
    expect(typed, [110]);
    for (var i = 0; i < 3; i++) {
      await tap('erase');
    }
    expect(shown(), 'Tape le numéro');

    // Read aloud: the keys and the number typed.
    expect(find.bySemanticsLabel('Effacer'), findsOneWidget);
    expect(find.bySemanticsLabel('Valider'), findsOneWidget);
    expect(find.bySemanticsLabel('7'), findsOneWidget);
  });

  testWidgets('the page of Al-Mulk: its number, then the meaning of its name', (
    tester,
  ) async {
    await create(tester);
    await open(tester, () => SurahCardPage(surah: 67, services: h.services));
    await pumpUntilFound(tester, find.text('À découvrir'));
    expect(find.text('30 versets · Mecquoise'), findsOneWidget);
    expect(find.text('Encore à découvrir'), findsNWidgets(2));
    await tapAndSettle(
      tester,
      byKey('surah-find'),
      until: find.text('Sourates 67 à 72'),
    );
    await tapAndSettle(
      tester,
      find.byType(BackButton),
      until: byKey('surah-find'),
    );

    // Learned today: nothing to do for its number, its meaning is left.
    await tester.runAsync(() => h.learnNumbers(const NumberGroup(67, 72)));
    await open(
      tester,
      () => SurahCardPage(
        key: const ValueKey('learned'),
        surah: 67,
        services: h.services,
      ),
    );
    await pumpUntilFound(tester, find.text('En cours'));
    await tapAndSettle(
      tester,
      byKey('surah-find'),
      until: find.byType(QuizQuestionView),
    );
    final session = (await tester.runAsync(
      () => h.progress.inProgress(QuizSessionKind.collection, 's67'),
    ))!;
    final item = session.items.first;
    expect(surahFactOf(item), (67, SurahFactKind.meaning));
    // The Arabic name shows only when the question names the surah.
    expect(
      find.text(quran.getSurahNameArabic(67)),
      item.context['names_surah'] == 'true' ? findsOneWidget : findsNothing,
    );
    // Leaving it promises no resume.
    await tapAndSettle(
      tester,
      byKey('quiz-close'),
      until: find.text('30 versets · Mecquoise'),
    );

    h.nextDay();
    await tester.runAsync(h.confirmNumbers);
    await open(
      tester,
      () => SurahCardPage(
        key: const ValueKey('won'),
        surah: 67,
        services: h.services,
      ),
    );
    await pumpUntilFound(tester, find.text('Complétée'));
    expect(find.textContaining('Su par cœur'), findsOneWidget);
  });

  testWidgets('a question about a name never shows the answer', (tester) async {
    await create(tester);
    await tester.runAsync(() async {
      await h.discoverNumbers(const NumberGroup(1, 6));
      // The questions of the first turn ask the number, those of the
      // second the name.
      var session = (await h.numbers.start.practice(const NumberGroup(1, 6)))!;
      while (session.items[session.current!.itemIndex].context['format'] ==
          'A') {
        session = (await h.answer(
          session,
          correct: true,
          recorder: h.numbers.record,
        )).session;
      }
    });
    await open(tester, () => CollectionPage(services: h.services));
    await pumpUntilFound(tester, find.text('Reprendre · Sourates 1 à 6'));
    await tapAndSettle(tester, byKey('collection-next'), until: question);
    await written(tester);
    final session = (await tester.runAsync(
      () =>
          h.progress.inProgress(QuizSessionKind.masteryPractice, 'numero:1-6'),
    ))!;
    final surah = session.items[session.current!.itemIndex].link.surah;
    expect(find.text(quran.getSurahNameArabic(surah)), findsNothing);
    expect(find.textContaining('$surah'), findsOneWidget);
  });

  testWidgets('the training on the meanings says where it resumes', (
    tester,
  ) async {
    await create(tester);
    await open(tester, () => CollectionPage(services: h.services));
    await pumpUntilFound(tester, byKey('collection-meanings'));
    await tapAndSettle(
      tester,
      byKey('collection-meanings'),
      until: find.byType(QuizQuestionView),
    );
    await tapAndSettle(
      tester,
      byKey('quiz-close'),
      until: find.text('Faire une pause ?'),
    );
    await tapAndSettle(
      tester,
      find.text('Arrêter pour l\'instant'),
      until: find.textContaining('Reprendre l\'entraînement'),
    );
  });

  group('320 wide, text ×2:', () {
    testWidgets('grid and surah page', (tester) async {
      await create(tester);
      narrow(tester);
      await tester.runAsync(() => h.learnNumbers(const NumberGroup(61, 66)));
      await open(tester, () => CollectionPage(services: h.services), scale: 2);
      await pumpUntilFound(tester, find.text('Les 114 sourates'));
      expect(tester.takeException(), isNull);
      await open(
        tester,
        () => SurahCardPage(
          key: const ValueKey('card'),
          surah: 63,
          services: h.services,
        ),
        scale: 2,
      );
      await pumpUntilFound(tester, find.text('SOURATE 63'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a number typed, its answer and the report', (tester) async {
      await create(tester);
      narrow(tester);
      await tester.runAsync(() => h.learnNumbers(const NumberGroup(61, 66)));
      h.nextDay();
      await open(tester, () => CollectionPage(services: h.services), scale: 2);
      await pumpUntilFound(tester, byKey('collection-next'));
      await tapAndSettle(
        tester,
        byKey('collection-next'),
        until: byKey('digit-1'),
      );
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 6; i++) {
        for (final digit in ['1', '1', '4', 'submit']) {
          final key = byKey('digit-$digit');
          await tester.ensureVisible(key);
          await tester.pump();
          await tester.tap(key);
          await tester.pump();
        }
        await pumpUntilFound(tester, byKey('mastery-continue'));
        expect(tester.takeException(), isNull);
        await tapAndSettle(
          tester,
          byKey('mastery-continue'),
          until: i < 5 ? byKey('digit-1') : byKey('mastery-back'),
        );
      }
      expect(tester.takeException(), isNull);
    });
  });
}
