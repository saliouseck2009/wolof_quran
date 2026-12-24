import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/widgets/home_actions_grid.dart';

void main() {
  Future<void> pumpGrid(
    WidgetTester tester,
    double width, {
    bool quizEntry = true,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: Scaffold(
            body: SingleChildScrollView(
              child: HomeActionsGrid(quizEntry: quizEntry),
            ),
          ),
        ),
      ),
    );
  }

  Rect shortcut(WidgetTester tester, String label) => tester.getRect(
    find.ancestor(of: find.text(label), matching: find.byType(InkWell)),
  );

  const labels = [
    'Sourates',
    'Mushaf',
    'Lecteur audio',
    'Objectifs',
    'Signets',
    'Quiz',
  ];

  /// The labels of each row, from the top and from the left.
  List<List<String>> rows(WidgetTester tester, {List<String> of = labels}) {
    final byTop = <double, List<String>>{};
    for (final label in of) {
      byTop.putIfAbsent(shortcut(tester, label).top, () => []).add(label);
    }
    return [
      for (final top in byTop.keys.toList()..sort())
        byTop[top]!..sort(
          (a, b) =>
              shortcut(tester, a).left.compareTo(shortcut(tester, b).left),
        ),
    ];
  }

  testWidgets('a phone width shows three shortcuts per row', (tester) async {
    await pumpGrid(tester, 342);

    expect(rows(tester), [
      ['Sourates', 'Mushaf', 'Lecteur audio'],
      ['Objectifs', 'Signets', 'Quiz'],
    ]);
    for (final label in labels) {
      expect(shortcut(tester, label).width, closeTo((342 - 2 * 16) / 3, 0.01));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('without the quiz the last place stays empty', (tester) async {
    await pumpGrid(tester, 342, quizEntry: false);

    expect(find.text('Quiz'), findsNothing);
    expect(rows(tester, of: labels.sublist(0, 5)), [
      ['Sourates', 'Mushaf', 'Lecteur audio'],
      ['Objectifs', 'Signets'],
    ]);
    // The columns stay aligned.
    expect(
      shortcut(tester, 'Objectifs').left,
      shortcut(tester, 'Sourates').left,
    );
    expect(shortcut(tester, 'Signets').left, shortcut(tester, 'Mushaf').left);
  });

  testWidgets('a tablet width shows every shortcut on one row', (tester) async {
    await pumpGrid(tester, 756);

    expect(rows(tester), [labels]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an enlarged text leaves two shortcuts per row', (tester) async {
    await pumpGrid(tester, 272, textScale: 2);

    expect(rows(tester), [
      ['Sourates', 'Mushaf'],
      ['Lecteur audio', 'Objectifs'],
      ['Signets', 'Quiz'],
    ]);
    expect(tester.takeException(), isNull);
  });
}
