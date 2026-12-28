import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/config/theme/readable_inks.dart';
import 'package:wolof_quran/core/config/theme/seasonal_theme.dart';
import 'package:wolof_quran/core/config/theme/theme.dart';

void main() {
  for (final season in SeasonalTheme.values) {
    for (final dark in [false, true]) {
      final name = '${season.id}, ${dark ? 'dark' : 'light'}';
      final material = MaterialTheme(season: season);
      ThemeData theme() => dark ? material.dark() : material.light();

      test('loaders and cursors take the colour of the app ($name)', () {
        final ink = theme().colorScheme.primaryInk;
        expect(theme().progressIndicatorTheme.color, ink);
        expect(theme().textSelectionTheme.cursorColor, ink);
      });

      test('borders are quiet, not the colour of the texts ($name)', () {
        final scheme = theme().colorScheme;
        expect(scheme.outlineVariant, isNot(scheme.onSurface));
      });

      test('each header chooses its own status bar icons ($name)', () {
        expect(theme().appBarTheme.systemOverlayStyle, isNull);
      });
    }
  }
}
