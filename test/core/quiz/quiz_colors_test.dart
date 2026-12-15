import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/quiz/quiz_colors.dart';

void main() {
  test('light palette matches the mockups', () {
    const c = QuizColors.light;
    expect(c.background, const Color(0xFFF7F4EC));
    expect(c.ink, const Color(0xFF1C2B28));
    expect(c.inkSecondary, const Color(0xFF55605D));
    expect(c.green, const Color(0xFF00695F));
    expect(c.greenDark, const Color(0xFF004D40));
    expect(c.gold, const Color(0xFFF6D06A));
    expect(c.goldDeep, const Color(0xFFE8B83A));
    expect(c.onGold, const Color(0xFF7A5F12));
    expect(c.success, const Color(0xFF2E9E6A));
    expect(c.error, const Color(0xFFD2553F));
    expect(c.onError, const Color(0xFFA63A26));
  });

  Future<QuizColors> resolve(WidgetTester tester, ThemeData theme) async {
    late QuizColors colors;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Builder(
          builder: (context) {
            colors = QuizColors.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    return colors;
  }

  testWidgets('falls back to the light palette, in dark mode too', (
    tester,
  ) async {
    expect(await resolve(tester, ThemeData.light()), QuizColors.light);
    expect(await resolve(tester, ThemeData.dark()), QuizColors.light);
  });

  testWidgets('a registered extension wins', (tester) async {
    final custom = QuizColors.light.copyWith(background: Colors.black);
    final colors = await resolve(
      tester,
      ThemeData.light().copyWith(extensions: [custom]),
    );
    expect(colors.background, Colors.black);
    expect(colors.ink, QuizColors.light.ink);
  });

  test('lerp goes from one palette to the other', () {
    final other = QuizColors.light.copyWith(ink: Colors.white);
    expect(QuizColors.light.lerp(other, 0).ink, QuizColors.light.ink);
    expect(QuizColors.light.lerp(other, 1).ink, Colors.white);
    expect(QuizColors.light.lerp(null, 0.5), QuizColors.light);
  });
}
