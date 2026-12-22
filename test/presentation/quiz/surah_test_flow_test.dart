import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_test.dart';
import 'package:wolof_quran/presentation/views/quiz/collection_page.dart';
import 'package:wolof_quran/presentation/views/quiz/medal_pages.dart';
import 'package:wolof_quran/presentation/views/quiz/surah_test_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/surah_test_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/medal_coin.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late QuizGameHarness h;
  const ikhlas = SurahTestPart(112, 1, 4);

  Future<void> create(WidgetTester tester) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve'],
        enabledGames: {'collection', 'epreuve'},
      );
    });
    addTearDown(() => tester.runAsync(h.dispose));
  }

  Future<void> open(
    WidgetTester tester,
    String route, [
    Object? arguments,
    double scale = 1,
  ]) => tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      onGenerateInitialRoutes: (_) => [
        quizTestRoutes(
          RouteSettings(name: route, arguments: arguments),
          h.services,
        ),
      ],
      onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
    ),
  );

  /// Every fact of [surah] found.
  Future<void> know(int surah) async {
    while (!(await h.collection())!.of(surah).completed) {
      await h.answer(await h.startCollection(surah: surah), correct: true);
    }
  }

  /// Plays a whole test without the screens.
  Future<QuizSession> pass(SurahTestPart part) async {
    var session = await h.surahTests.start(part);
    while (session.current != null) {
      session = (await h.answer(session, correct: true)).session;
    }
    return session;
  }

  /// Answers the question on screen, then « Question suivante ».
  Future<void> answer(
    WidgetTester tester,
    SurahTestPart part, {
    required bool right,
    required Finder until,
  }) async {
    final session = (await tester.runAsync(
      () => h.progress.inProgress(QuizSessionKind.surahTest, part.ref),
    ))!;
    final item = session.items[session.current!.itemIndex];
    final index = right
        ? item.correctIndex
        : item.choices.indexWhere((choice) => !choice.correct);
    await tapAndSettle(
      tester,
      find.byKey(ValueKey('answer-$index')),
      until: find.byKey(const ValueKey('test-next')),
    );
    expect(
      find.text(right ? 'Bonne réponse !' : 'Pas cette fois'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('test-next')),
      until: until,
    );
  }

  final question = find.byKey(const ValueKey('answer-0'));

  void screen(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('Al-Ikhlas from its page to its medal, back in the '
      'collection', (tester) async {
    await create(tester);
    screen(tester, const Size(390, 1400));
    await tester.runAsync(() => know(112));
    await open(tester, CollectionPage.routeName);
    await pumpUntilFound(tester, find.text('Les 114 sourates'));
    await tapAndSettle(
      tester,
      find.text('Juz ‘Amma'),
      until: find.byKey(const ValueKey('surah-112')),
    );
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('surah-112')),
      until: find.byKey(const ValueKey('surah-test')),
    );
    expect(
      find.text('Une épreuve de 3 questions sur ses versets'),
      findsOneWidget,
    );
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('surah-test')),
      until: find.byKey(const ValueKey('test-start')),
    );
    expect(find.textContaining('Réussis-les toutes'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('test-start')),
      until: question,
    );
    for (var i = 0; i < 3; i++) {
      await answer(
        tester,
        ikhlas,
        right: true,
        until: i < 2 ? question : find.text('MÉDAILLE DE SOURATE'),
      );
    }
    expect(find.text('Al-Ikhlas · 112'), findsOneWidget);
    expect(find.byType(MedalRays), findsWidgets);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('test-back')),
      until: find.text('1 sourate complétée'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SurahTestPage), findsNothing);

    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('collection-medals')),
      until: find.text('Sourates du Coran'),
    );
    expect(find.text('Al-Ikhlas'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Sourates du Coran')).dy,
      lessThan(tester.getTopLeft(find.text('Récits du Coran')).dy),
    );
    await tapAndSettle(
      tester,
      find.text('Al-Ikhlas'),
      until: find.text('Voir la sourate'),
    );
    expect(find.text('3 / 3'), findsOneWidget);
  });

  testWidgets('a mistake on Al-Ikhlas: the score, the verse to read again, '
      'then another try', (tester) async {
    await create(tester);
    await open(tester, SurahTestPage.routeName, const SurahCardArguments(112));
    await pumpUntilFound(tester, find.text("Commencer l'épreuve"));
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('test-start')),
      until: question,
    );
    await answer(tester, ikhlas, right: false, until: question);
    await answer(tester, ikhlas, right: true, until: question);
    await answer(tester, ikhlas, right: true, until: find.text('2 / 3'));
    expect(find.textContaining('Il en faut 3'), findsOneWidget);

    // Leaving without reading the mistake does not open another try.
    await tapAndSettle(
      tester,
      find.byIcon(Icons.close_rounded),
      until: find.descendant(
        of: find.byType(SurahTestPage),
        matching: find.text('Revoir mes erreurs'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Repasser l'épreuve"), findsNothing);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('test-start')),
      until: find.text('1 sur 1'),
    );
    await tapAndSettle(
      tester,
      find.text("Repasser l'épreuve"),
      until: question,
    );
    expect(find.byType(SurahTestGamePage), findsOneWidget);
  });

  testWidgets('the other verses are new the first time only, the choice is '
      'marked', (tester) async {
    await create(tester);
    screen(tester, const Size(390, 3000));
    await open(
      tester,
      SurahTestGamePage.routeName,
      const SurahTestArguments(ikhlas),
    );
    await pumpUntilFound(tester, question);
    final session = (await tester.runAsync(
      () => h.progress.inProgress(QuizSessionKind.surahTest, ikhlas.ref),
    ))!;
    final item = session.items.first;
    await tapAndSettle(
      tester,
      find.byKey(
        ValueKey('answer-${item.choices.indexWhere((c) => !c.correct)}'),
      ),
      until: find.byKey(const ValueKey('test-next')),
    );
    expect(find.text('BONNE RÉPONSE'), findsOneWidget);
    expect(find.text('TON CHOIX'), findsOneWidget);
    expect(find.text('NOUVEAU'), findsNWidgets(2));
    expect(find.text('+2 versets'), findsOneWidget);
  });

  testWidgets('Ya-Sin: two parts, then « Partie 1 réussie »', (tester) async {
    await create(tester);
    const second = SurahTestPart(36, 61, 83);
    await tester.runAsync(() => pass(second));
    await open(tester, SurahTestPage.routeName, const SurahCardArguments(36));
    await pumpUntilFound(tester, find.text('ÉPREUVE EN 2 PARTIES'));
    expect(find.text('Partie 1 · versets 1 à 60'), findsOneWidget);
    expect(find.text('Réussie'), findsOneWidget);
    expect(
      find.text('1 partie sur 2 · la médaille à la dernière'),
      findsOneWidget,
    );
  });

  testWidgets('Ya-Sin: a part failed, read again then passed shows as passed '
      'back in the list', (tester) async {
    await create(tester);
    const first = SurahTestPart(36, 1, 60);
    await tester.runAsync(() => pass(const SurahTestPart(36, 61, 83)));
    await tester.runAsync(() async {
      // One question left, already failed.
      var session = await h.surahTests.start(first);
      for (var i = 0; i < 7; i++) {
        session = (await h.answer(session, correct: i > 1)).session;
      }
    });
    await open(tester, SurahTestPage.routeName, const SurahCardArguments(36));
    await pumpUntilFound(tester, find.text('Reprendre'));
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('part-1')),
      until: question,
    );
    await answer(tester, first, right: true, until: find.text('6 / 8'));
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('test-review')),
      until: find.text('1 sur 2'),
    );
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('review-next')),
      until: find.text('2 sur 2'),
    );
    await tapAndSettle(
      tester,
      find.text('Plus tard'),
      until: find.text('Passer'),
    );
    expect(find.text('Revoir'), findsNothing);
  });

  testWidgets('without the test switched on, the page of a surah shows no '
      'medal', (tester) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve'],
        enabledGames: {'collection'},
      );
      await know(112);
    });
    addTearDown(() => tester.runAsync(h.dispose));
    await open(tester, SurahCardPage.routeName, const SurahCardArguments(112));
    await pumpUntilFound(tester, find.text('SOURATE 112'));
    expect(find.byKey(const ValueKey('surah-medal')), findsNothing);
    expect(find.byKey(const ValueKey('surah-test')), findsNothing);
  });

  group('320 wide, text ×2:', () {
    testWidgets('the longest verse asked, the longest answers', (tester) async {
      await create(tester);
      screen(tester, const Size(320, 640));
      final catalog = (await tester.runAsync(h.epreuve.catalog))!;
      for (final (part, ayah, format) in const [
        (SurahTestPart(8, 1, 60), 60, 'B'),
        (SurahTestPart(2, 181, 240), 220, 'A'),
      ]) {
        // A draw that asks this verse first, in this format.
        h.testSeed = List.generate(5000, (i) => i).firstWhere((seed) {
          final first = const SurahTestPlan(SurahTestRules())
              .draw(
                part,
                quran.getVerseCount(part.surah),
                catalog,
                Random(seed),
              )
              .first;
          return first.ayah == ayah && first.format == format;
        });
        await open(
          tester,
          SurahTestGamePage.routeName,
          SurahTestArguments(part),
          2,
        );
        await pumpUntilFound(tester, question);
        expect(tester.takeException(), isNull);
        final session = (await tester.runAsync(
          () => h.progress.inProgress(QuizSessionKind.surahTest, part.ref),
        ))!;
        expect(session.items.first.link.ayah, ayah);
        final button = find.byKey(
          ValueKey('answer-${session.items.first.correctIndex}'),
        );
        await tester.ensureVisible(button);
        await tester.pump();
        await tester.tapAt(
          tester.getRect(button).topCenter + const Offset(0, 30),
        );
        await pumpUntilFound(tester, find.byKey(const ValueKey('test-next')));
        expect(find.text('Bonne réponse !'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.runAsync(h.progress.clear);
      }
    });

    testWidgets('rule, parts, failure, review, medal and shared image', (
      tester,
    ) async {
      await create(tester);
      screen(tester, const Size(320, 640));
      // First, so that what the repositories keep is read in real time.
      final failed = (await tester.runAsync(() async {
        var session = await h.surahTests.start(ikhlas);
        while (session.current != null) {
          session = (await h.answer(session, correct: false)).session;
        }
        return session;
      }))!;
      Future<void> shows(String route, Object? arguments, Finder until) async {
        await open(tester, route, arguments, 2);
        await pumpUntilFound(tester, until);
        expect(tester.takeException(), isNull, reason: route);
      }

      await shows(
        SurahTestPage.routeName,
        const SurahCardArguments(63),
        find.byKey(const ValueKey('test-start')),
      );
      await shows(
        SurahTestPage.routeName,
        const SurahCardArguments(2),
        find.text('ÉPREUVE EN 5 PARTIES'),
      );
      await shows(
        SurahTestEndPage.routeName,
        SurahTestEndArguments(failed),
        find.text('0 / 3'),
      );
      await shows(
        SurahTestReviewPage.routeName,
        const SurahTestArguments(ikhlas),
        find.text('Mes erreurs'),
      );
      const yasin = SurahTestPart(36, 1, 60);
      final won = (await tester.runAsync(() async {
        final part = await pass(yasin);
        await h.surahTestRepository.markReviewed(ikhlas);
        return (part, await pass(ikhlas));
      }))!;
      await shows(
        SurahTestEndPage.routeName,
        SurahTestEndArguments(won.$1),
        find.text('Partie 1 réussie !'),
      );
      await shows(
        SurahTestEndPage.routeName,
        SurahTestEndArguments(won.$2),
        find.text('MÉDAILLE DE SOURATE'),
      );
      await shows(
        MedalPage.routeName,
        MedalArguments.surah(112),
        find.text('Al-Ikhlas'),
      );
      await shows(
        MedalSharePage.routeName,
        MedalArguments.surah(112),
        find.text('Épreuve réussie · 1 médaille de sourate'),
      );
      await shows(MedalsPage.routeName, null, find.text('Mes médailles'));
      await tester.scrollUntilVisible(find.text('Sourates du Coran'), 300);
      expect(tester.takeException(), isNull);
    });
  });
}
