import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/presentation/views/quiz/challenge_page.dart';

import '../../support/quiz/fit_phones.dart';
import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the start page of the challenge fits, in both modes', (
    tester,
  ) async {
    late QuizGameHarness h;
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates'],
        enabledGames: {'defi'},
      );
      await h.challenge.load();
      await h.services.resources();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    addTearDown(tester.view.reset);
    setFitPhone(tester, fitPhones.first);
    await tester.pumpWidget(
      MaterialApp(home: ChallengePage(services: h.services)),
    );
    await pumpUntilFound(tester, find.byKey(const ValueKey('defi-start')));
    final tooTall = <String>[];
    for (final mode in ['vies', 'sans-faute']) {
      await tester.tap(find.byKey(ValueKey('defi-mode-$mode')));
      for (final phone in fitPhones) {
        setFitPhone(tester, phone);
        await tester.pump();
        final extent = hiddenHeight(tester, find.byType(ChallengePage));
        if (extent > 0.5) tooTall.add('$mode $phone: $extent');
      }
      setFitPhone(tester, fitPhones.first);
      await tester.pump();
    }
    expect(tooTall, isEmpty, reason: tooTall.join(', '));
  });
}
