import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
