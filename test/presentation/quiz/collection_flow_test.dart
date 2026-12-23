import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_facts_catalog.dart';
import 'package:wolof_quran/domain/usecases/quiz/collection_usecases.dart';
import 'package:wolof_quran/presentation/views/quiz/collection_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_question_view.dart';
import 'package:wolof_quran/presentation/widgets/quiz/medal_coin.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_text_styles.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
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
    });
    addTearDown(() => tester.runAsync(h.dispose));
  }

  /// Finds the first [count] facts of [surah] through its page.
  Future<void> discover(int surah, int count) async {
    for (var i = 0; i < count; i++) {
      await h.answer(await h.startCollection(surah: surah), correct: true);
    }
  }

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
    expect(find.text('Commencer la collection'), findsOneWidget);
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
    await tester.runAsync(() => discover(67, 1));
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

  testWidgets('from the page of Al-Mulk, the last fact completes it: '
      'FunCollFin, then the training goes on', (tester) async {
    await create(tester);
    await tester.runAsync(() => discover(67, 2));
    await open(tester, () => SurahCardPage(surah: 67, services: h.services));
    await pumpUntilFound(tester, find.text('2 savoirs sur 3'));
    expect(find.text('30 versets · Mecquoise'), findsOneWidget);
    expect(find.text('Encore à découvrir'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('surah-find')),
      until: find.byType(QuizQuestionView),
    );
    expect(find.byKey(const ValueKey('last-fact')), findsOneWidget);

    final session = await tester.runAsync(
      () => h.progress.inProgress(QuizSessionKind.collection, 's67'),
    );
    final answer = session!.items.first.correctIndex;
    await tapAndSettle(
      tester,
      find.byKey(ValueKey('answer-$answer')),
      until: find.byKey(const ValueKey('result-panel')),
    );
    expect(find.textContaining('AL-MULK · 67:'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.text('Continuer'),
      until: find.text('Al-Mulk est à toi !'),
    );
    expect(find.text('1 sur 114'), findsOneWidget);
    // The rays are for the medals.
    expect(find.byType(MedalRays), findsNothing);
    expect(find.text('NOUVEAU'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.text('Continuer l\'entraînement · 1 / 10'),
      until: find.byKey(const ValueKey('answer-0')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Al-Mulk est à toi !'), findsNothing);
    expect(find.byKey(const ValueKey('result-panel')), findsNothing);
  });

  testWidgets('the card never gives the answer', (tester) async {
    await create(tester);
    // Number found: the name is asked next.
    await tester.runAsync(() => discover(67, 1));
    await open(tester, () => SurahCardPage(surah: 67, services: h.services));
    await pumpUntilFound(tester, find.text('1 savoir sur 3'));
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('surah-find')),
      until: find.byType(QuizQuestionView),
    );
    expect(
      find.text(frenchSpaces('Quelle est la sourate numéro 67 ?')),
      findsOneWidget,
    );
    expect(find.text(quran.getSurahNameArabic(67)), findsNothing);
  });

  testWidgets('a label never tells the number that is asked', (tester) async {
    await create(tester);
    await open(tester, () => SurahCardPage(surah: 67, services: h.services));
    await pumpUntilFound(tester, find.text('0 savoir sur 3'));
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('surah-find')),
      until: find.byType(QuizQuestionView),
    );
    expect(
      find.text(frenchSpaces('Quel est le numéro de la sourate Al-Mulk ?')),
      findsOneWidget,
    );
    final withNumber = tester
        .widgetList<Text>(find.byType(Text))
        .where((text) => (text.data ?? '').contains('67'));
    // Only the answer itself.
    expect(withNumber, hasLength(1));
  });

  testWidgets('leaving a training: the mixed one says where it resumes, the '
      'one of a surah closes at once', (tester) async {
    await create(tester);
    await open(tester, () => SurahCardPage(surah: 67, services: h.services));
    await pumpUntilFound(tester, find.text('0 savoir sur 3'));
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('surah-find')),
      until: find.byType(QuizQuestionView),
    );
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('quiz-close')),
      until: find.text('0 savoir sur 3'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(QuizQuestionView), findsNothing);

    await open(
      tester,
      () => CollectionPage(key: const ValueKey('page'), services: h.services),
    );
    await pumpUntilFound(
      tester,
      find.byKey(const ValueKey('collection-train')),
    );
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('collection-train')),
      until: find.byType(QuizQuestionView),
    );
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('quiz-close')),
      until: find.text('Faire une pause ?'),
    );
    await tapAndSettle(
      tester,
      find.text('Arrêter pour l\'instant'),
      until: find.text('Reprendre l\'entraînement'),
    );
  });

  group('320 wide, text ×2:', () {
    testWidgets('grid and surah page', (tester) async {
      await create(tester);
      narrow(tester);
      await tester.runAsync(() => discover(63, 1));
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

    testWidgets('question and completed surah', (tester) async {
      await create(tester);
      narrow(tester);
      await tester.runAsync(() => discover(63, 2));
      final collection = (await tester.runAsync(() => h.collection()))!;
      final missing = collection.of(63).missing;
      await open(
        tester,
        () => SurahCardPage(surah: 63, services: h.services),
        scale: 2,
      );
      await pumpUntilFound(tester, find.byKey(const ValueKey('surah-find')));
      await tapAndSettle(
        tester,
        find.byKey(const ValueKey('surah-find')),
        until: find.byType(QuizQuestionView),
      );
      expect(tester.takeException(), isNull);
      final session = (await tester.runAsync(
        () => h.progress.inProgress(QuizSessionKind.collection, 's63'),
      ))!;
      expect(surahFactOf(session.items.first), (63, missing));
      expect(missing, SurahFactKind.meaning);
      await tapAndSettle(
        tester,
        find.byKey(ValueKey('answer-${session.items.first.correctIndex}')),
        until: find.byKey(const ValueKey('result-panel')),
      );
      await tapAndSettle(
        tester,
        find.text('Continuer'),
        until: find.byKey(const ValueKey('surah-completed-continue')),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
