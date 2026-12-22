import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/usecases/quiz/question_pool.dart';
import 'package:wolof_quran/presentation/views/quiz/duel_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/duel_page.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

/// Nothing of a duel goes past the screen, from a small phone up. With the
/// fonts of the app: those of the tests are much wider.
void main() {
  // Screen, status bar, system bar.
  const phones = [
    (Size(360, 640), 24.0, 0.0),
    (Size(360, 640), 28.0, 24.0),
    (Size(375, 667), 20.0, 0.0),
    (Size(360, 780), 32.0, 24.0),
    (Size(390, 844), 47.0, 34.0),
    (Size(412, 915), 32.0, 24.0),
    (Size(430, 932), 59.0, 34.0),
  ];

  setUpAll(() async {
    for (final (family, files) in [
      ('Hafs', ['KfgqpcHafsUthmanicScriptRegular-1jGEe']),
      (
        'Poppins',
        [
          for (final weight in [
            'Regular',
            'Medium',
            'SemiBold',
            'Bold',
            'ExtraBold',
          ])
            'Poppins-$weight',
        ],
      ),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        final bytes = File('fonts/$file.ttf').readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
  });

  void setPhone(WidgetTester tester, (Size, double, double) phone) {
    final (size, top, bottom) = phone;
    final insets = FakeViewPadding(top: top, bottom: bottom);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1
      ..padding = insets
      ..viewPadding = insets;
  }

  Future<QuizGameHarness> create(WidgetTester tester) async {
    late QuizGameHarness h;
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates', 'devine'],
        enabledGames: {'duel'},
      );
      await h.surahFacts.catalog();
      await h.devine.catalog();
      await h.services.resources();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    addTearDown(tester.view.reset);
    return h;
  }

  /// What does not fit, for each vertical scroll view under [root].
  double hidden(WidgetTester tester, Finder root) => tester
      .stateList<ScrollableState>(
        find.descendant(of: root, matching: find.byType(Scrollable)),
      )
      .where((state) => state.position.axis == Axis.vertical)
      .fold(0, (most, state) {
        final extent = state.position.maxScrollExtent;
        return extent > most ? extent : most;
      });

  Finder key(String value) => find.byKey(ValueKey(value));

  testWidgets('the start page fits', (tester) async {
    final h = await create(tester);
    setPhone(tester, phones.first);
    await tester.pumpWidget(MaterialApp(home: DuelPage(services: h.services)));
    await pumpUntilFound(tester, key('duel-start'));
    for (final phone in phones) {
      setPhone(tester, phone);
      await tester.pump();
      expect(hidden(tester, find.byType(DuelPage)), 0, reason: '$phone');
    }
  });

  for (final (theme, total) in [
    (QuestionTheme.stories, 132),
    (QuestionTheme.surahs, 400),
  ]) {
    testWidgets('every question of ${theme.id} fits, then its result', (
      tester,
    ) async {
      final h = await create(tester);
      setPhone(tester, phones.first);
      await tester.pumpWidget(
        MaterialApp(
          home: DuelGamePage(
            arguments: DuelGameArguments(
              names: ('Awa', 'Moussa'),
              count: total,
              theme: theme,
            ),
            services: h.services,
          ),
        ),
      );
      await pumpUntilFound(tester, key('duel-ready-1'));
      await tester.tap(key('duel-ready-1'));
      await tester.tap(key('duel-ready-2'));
      await tester.pump();
      await tester.pump();

      final tooTall = <String>[];
      Future<void> check(String step) async {
        for (final phone in phones) {
          setPhone(tester, phone);
          await tester.pump();
          final extent = hidden(tester, find.byType(DuelGamePage));
          if (extent > 0.5) tooTall.add('$step $phone: $extent');
        }
      }

      for (var number = 1; number <= total; number++) {
        await check('question $number');
        await tester.pump(const Duration(seconds: 20));
        await tester.pump();
        await check('result $number');
        await tester.pump(const Duration(seconds: 4));
      }
      // The duel is saved at its end.
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)),
        );
        await tester.pump();
      }
      expect(tooTall, isEmpty, reason: '${tooTall.length}');
    });
  }
}
