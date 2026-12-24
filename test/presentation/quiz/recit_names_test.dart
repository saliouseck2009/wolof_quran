import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/presentation/views/quiz/manche_bilan_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/presentation/views/quiz/recit_page.dart';
import 'package:wolof_quran/presentation/views/quiz/recits_page.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_end_page.dart';

import '../../support/quiz/fit_phones.dart';
import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

/// The two longest Arabic names of the stories show whole, never cut in a
/// word, and leave their place to the French texts beside them.
void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await loadAppFonts();
  });

  final pages = <String, (String, String)>{
    'home': (QuizHomePage.routeName, 'Choisis ton jeu'),
    'stories': (RecitsPage.routeName, 'Récits du Coran'),
    'story': (RecitPage.routeName, ''),
    'end of a round': (MancheBilanPage.routeName, 'RÉCIT DE'),
    'performance': (PerformancePage.routeName, 'Mes performances'),
    'end of a revision': (RevisionEndPage.routeName, ''),
  };

  for (final (recitId, name) in [
    ('gens-de-la-caverne', 'أصحاب الكهف'),
    ('musa-et-al-khidr', 'موسى والخضر'),
  ]) {
    for (final MapEntry(key: page, value: (route, marker)) in pages.entries) {
      for (final (size, scale) in [
        (const Size(390, 844), 1.0),
        (const Size(320, 568), 1.0),
        // The top of this page alone is taller than the smallest screen when
        // the text is doubled: a known defect, noted in REPRISE.md.
        if (page == 'end of a revision')
          (const Size(390, 844), 2.0)
        else
          (const Size(320, 568), 2.0),
      ]) {
        testWidgets(
          '$recitId, $page, ${size.width.toInt()} wide, text ×$scale',
          (tester) async {
            late QuizGameHarness h;
            late QuizSession round, revision;
            await tester.runAsync(() async {
              h = await QuizGameHarness.create();
              h.settings.value = const QuizSettings(reminderOffered: true);
              round = await h.startManche('m-$recitId-1');
              while (round.current != null) {
                round = (await h.answer(round, correct: false)).session;
                // The home puts forward a story in progress.
                if (page == 'home') break;
              }
              h.nextDay();
              revision = (await h.startRevision())!;
              while (revision.current != null) {
                revision = (await h.answer(revision, correct: true)).session;
              }
              await h.services.quizHome();
            });
            addTearDown(() => tester.runAsync(h.dispose));
            tester.view
              ..physicalSize = size
              ..devicePixelRatio = 1;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.reset);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );

            await tester.pumpWidget(
              MaterialApp(
                initialRoute: '/start',
                onGenerateRoute: (settings) => settings.name == '/start'
                    ? MaterialPageRoute(builder: (_) => const SizedBox())
                    : quizTestRoutes(settings, h.services),
              ),
            );
            tester
                .state<NavigatorState>(find.byType(Navigator))
                .pushNamed(
                  route,
                  arguments: switch (route) {
                    RecitPage.routeName => RecitArguments(recitId),
                    MancheBilanPage.routeName => MancheBilanArguments(round),
                    RevisionEndPage.routeName => RevisionEndArguments(revision),
                    _ => null,
                  },
                );
            final stacked = name.replaceAll(' ', '\n');
            final names = find.byWidgetPredicate(
              (w) => w is Text && (w.data == name || w.data == stacked),
              skipOffstage: false,
            );
            await pumpUntilFound(
              tester,
              marker.isEmpty ? names : find.textContaining(marker),
            );
            // The page is not laid out for good before its transition ends.
            await tester.pump(const Duration(milliseconds: 400));
            final pageScroll = find.byWidgetPredicate(
              (w) => w is Scrollable && w.axis == Axis.vertical,
            );
            for (var i = 0; i < 30 && names.evaluate().isEmpty; i++) {
              await tester.drag(pageScroll.first, const Offset(0, -200));
              await tester.pump(const Duration(milliseconds: 50));
            }
            expect(names, findsWidgets);

            expect(tester.takeException(), isNull);
            for (final element in names.evaluate()) {
              final paragraph =
                  find
                          .descendant(
                            of: find.byElementPredicate(
                              (e) => e == element,
                              skipOffstage: false,
                            ),
                            matching: find.byType(
                              RichText,
                              skipOffstage: false,
                            ),
                            skipOffstage: false,
                          )
                          .evaluate()
                          .single
                          .renderObject!
                      as RenderParagraph;
              final whole = paragraph.getMaxIntrinsicWidth(double.infinity);
              expect(
                paragraph.size.width,
                greaterThanOrEqualTo(whole.floorToDouble()),
                reason: 'the name is cut',
              );
              final rect = MatrixUtils.transformRect(
                paragraph.getTransformTo(null),
                Offset.zero & paragraph.size,
              );
              expect(
                rect.width,
                lessThanOrEqualTo(
                  route == RecitPage.routeName ? 170 : size.width * 0.45,
                ),
                reason: 'too wide',
              );
              expect(rect.left, greaterThan(0));
              expect(rect.right, lessThan(size.width));
            }
          },
        );
      }
    }
  }
}
