import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  testWidgets('follows the theme of the app', (tester) async {
    Future<QuizColors> resolve(ThemeData theme) async {
      late QuizColors colors;
      await tester.pumpWidget(
        Theme(
          data: theme,
          child: Builder(
            builder: (context) {
              colors = QuizColors.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      return colors;
    }

    expect(await resolve(ThemeData.light()), same(QuizColors.light));
    expect(await resolve(ThemeData.dark()), same(QuizColors.dark));
  });

  test('the clock of the phone is readable over the background', () {
    expect(QuizColors.light.statusBar, SystemUiOverlayStyle.dark);
    expect(QuizColors.dark.statusBar, SystemUiOverlayStyle.light);
  });

  // WCAG AA: 4.5 for a text. The light palette comes from the mockups; the
  // dark one is ours, so every text is checked on each fill that carries it.
  test('every text of the dark palette is readable on its fills', () {
    const c = QuizColors.dark;
    final pages = [c.background, c.listBackground, c.surface];
    final warm = [c.hintBackground, c.revisionBand, c.halo, c.goldPill];
    final pairs = <String, (Color, List<Color>)>{
      'ink': (c.ink, [...pages, ...warm, c.greenLight, c.storyTile]),
      'inkBody': (c.inkBody, pages),
      'inkSecondary': (c.inkSecondary, [...pages, ...warm, c.greenLight]),
      'inkMuted': (c.inkMuted, pages),
      'green': (c.green, [...pages, c.greenLight, c.storyTile]),
      'greenInk': (c.greenInk, [c.surface, c.greenLight, c.progressFill]),
      'onGreenSoft': (c.onGreenSoft, [c.greenHeader, c.greenDark]),
      'goldSoft': (c.goldSoft, [c.greenHeader, c.greenDark]),
      'successOnDark': (c.successOnDark, [c.greenHeader, c.greenDark]),
      'goldInk': (c.goldInk, [c.gold, c.goldDeep]),
      'brownInk': (c.brownInk, [...warm, c.goldHeader]),
      'onGold': (c.onGold, [...pages, ...warm]),
      'onHint': (c.onHint, warm),
      'onNotice': (c.onNotice, [c.halo]),
      'onSuccess': (c.onSuccess, [c.surface, c.successBackground, c.rightCard]),
      'onError': (c.onError, [c.surface, c.errorBackground, c.wrongCard]),
      'danger': (c.danger, pages),
      'onStreak': (c.onStreak, [c.streakBackground]),
      'onDisabled': (c.onDisabled, [c.disabled]),
      'onFill': (
        c.onFill,
        [c.greenFill, c.greenHeader, c.success, c.error, c.revisionHeader],
      ),
      'onPractice': (c.onPractice, [c.practice.reading, c.practice.quiz]),
      'tab': (c.green, [c.tab]),
      for (final (i, (fill, ink)) in c.recitTiles.indexed)
        'recitTiles[$i]': (ink, [fill]),
    };
    for (final ink in [c.ink, c.inkBody, c.inkSecondary, c.onHint]) {
      pairs['$ink on a leaf'] = (ink, [c.leaf.paper]);
    }
    pairs.forEach((name, pair) {
      for (final fill in pair.$2) {
        expect(
          _contrast(pair.$1, fill),
          greaterThanOrEqualTo(4.5),
          reason: '$name on $fill',
        );
      }
    });
  });
}

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}
