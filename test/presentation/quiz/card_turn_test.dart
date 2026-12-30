import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/presentation/widgets/quiz/card_turn.dart';

void main() {
  Future<void> show(
    WidgetTester tester,
    int index, {
    TextDirection direction = TextDirection.ltr,
    bool reduced = false,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Directionality(
        textDirection: direction,
        child: Center(
          child: SizedBox(
            width: 300,
            height: 400,
            child: CardTurn(
              index: index,
              inset: 16,
              rise: 12,
              top: 24,
              radius: 20,
              child: Center(key: ValueKey(index), child: Text('card $index')),
            ),
          ),
        ),
      ),
    ),
  );

  final middle = const Offset(400, 300);
  Offset place(WidgetTester tester, int index) =>
      tester.getCenter(find.text('card $index'));

  CustomPaint paint(WidgetTester tester) => tester.widget(
    find.descendant(
      of: find.byType(CardTurn),
      matching: find.byType(CustomPaint),
    ),
  );

  testWidgets('forward, the card leaves and shows the next one under it', (
    tester,
  ) async {
    await show(tester, 1);
    await show(tester, 2);
    await tester.pump(const Duration(milliseconds: 100));
    // Only one card for a screen reader, and it stays in the middle.
    expect(find.text('card 1'), findsNothing);
    expect(place(tester, 2).dx, closeTo(middle.dx, 0.5));
    expect(paint(tester).foregroundPainter, isNotNull);
    expect(paint(tester).painter, isNull);

    await tester.pumpAndSettle();
    expect(place(tester, 2), middle);
    expect(paint(tester).foregroundPainter, isNull);
  });

  for (final (direction, side) in const [
    (TextDirection.ltr, -1),
    (TextDirection.rtl, 1),
  ]) {
    testWidgets('back, the card comes again from its side, $direction', (
      tester,
    ) async {
      await show(tester, 2, direction: direction);
      await show(tester, 1, direction: direction);
      await tester.pump();
      expect((place(tester, 1).dx - middle.dx) * side, greaterThan(200));
      expect(paint(tester).painter, isNotNull);
      await tester.pumpAndSettle();
      expect(place(tester, 1), middle);
      expect(paint(tester).painter, isNull);
    });
  }

  testWidgets('touched quickly, it ends on the last card', (tester) async {
    await show(tester, 1);
    for (final index in [2, 3, 2, 3, 4]) {
      await show(tester, index);
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pumpAndSettle();
    expect(place(tester, 4), middle);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with fewer animations, nothing moves', (tester) async {
    await show(tester, 1, reduced: true);
    await show(tester, 2, reduced: true);
    await tester.pump(const Duration(milliseconds: 50));
    expect(place(tester, 2), middle);
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pumpAndSettle();
    expect(paint(tester).foregroundPainter, isNull);
  });
}
