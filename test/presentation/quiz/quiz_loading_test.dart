import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_content_unavailable.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_entry_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_loading.dart';

void main() {
  /// A page that opens a game; the game is replaced by its result, and the
  /// result by a second game, as « Manche suivante » does.
  Future<int> loads(WidgetTester tester, {required bool reloadOnReturn}) async {
    var loads = 0;
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: QuizLoading<int>(
          reloadOnReturn: reloadOnReturn,
          load: () async => ++loads,
          builder: (context, value, _) => Text('load $value'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Route<void> page(String name) =>
        MaterialPageRoute<void>(builder: (_) => Text(name));
    navigator.currentState!.push(page('game'));
    await tester.pumpAndSettle();
    navigator.currentState!.pushReplacement(page('result'));
    await tester.pumpAndSettle();
    navigator.currentState!.pushReplacement(page('second game'));
    await tester.pumpAndSettle();
    expect(loads, 1);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    return loads;
  }

  testWidgets('loads again when the page is back on screen', (tester) async {
    expect(await loads(tester, reloadOnReturn: true), 2);
    expect(find.text('load 2'), findsOneWidget);
  });

  testWidgets('a game keeps what it loaded', (tester) async {
    expect(await loads(tester, reloadOnReturn: false), 1);
  });

  group('a page that cannot open', () {
    Widget app(Future<int> Function() load) => MaterialApp(
      locale: const Locale('fr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routes: {QuizEntryPage.routeName: (_) => const Text('door of the quiz')},
      home: QuizLoading<int>(
        load: load,
        builder: (context, value, _) => Text('load $value'),
      ),
    );

    testWidgets('says it simply, and tries again', (tester) async {
      var tries = 0;
      await tester.pumpWidget(
        app(() async => ++tries == 1 ? throw StateError('database') : tries),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('pas marché'), findsOneWidget);
      expect(find.textContaining('database'), findsNothing);

      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('load 2'), findsOneWidget);
    });

    testWidgets('goes to the download when the content is missing', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(() async => throw const QuizContentUnavailable('recits')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('door of the quiz'), findsOneWidget);
    });
  });
}
