// The quiz home with the content as it is published: the games of
// `docs/quiz/config/regles.json` that are open, and no other.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_features.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

const _tiles = {
  'recits': 'home-recits',
  'manche_rapide': 'home-quick-round',
  'maitrise': 'home-maitrise',
  'ma_priere': 'home-prayer',
  'devine': 'home-devine',
  'defi': 'home-defi',
  'duel': 'home-duel',
  'collection': 'home-collection',
  'memorisation': 'home-memorisation',
};

void main() {
  testWidgets('the home shows the published games, and no other', (
    tester,
  ) async {
    final rules =
        jsonDecode(File('docs/quiz/config/regles.json').readAsStringSync())
            as Map;
    final waves = rules['vagues_actives'] as List;
    bool isOpen(String id) {
      final game = (rules['jeux'] as Map)[id] as Map;
      return game['active'] as bool && waves.contains(game['vague']);
    }

    late QuizGameHarness h;
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: QuizFeatures.requiredPackIds(),
        asPublished: true,
      );
      // Cached futures must start outside the fake clock.
      await h.services.quizHome();
      await h.services.resources();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: QuizHomePage(services: h.services),
        onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
      ),
    );
    await pumpUntilFound(tester, find.byKey(const ValueKey('home-recits')));
    for (final MapEntry(key: id, value: tile) in _tiles.entries) {
      expect(
        find.byKey(ValueKey(tile)),
        isOpen(id) ? findsOneWidget : findsNothing,
        reason: id,
      );
    }
    expect(tester.takeException(), isNull);
  });
}
