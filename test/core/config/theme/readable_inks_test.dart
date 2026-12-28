import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/config/theme/readable_inks.dart';
import 'package:wolof_quran/core/config/theme/seasonal_theme.dart';
import 'package:wolof_quran/core/config/theme/theme.dart';

double _contrast(Color ink, Color surface) {
  final a = ink.computeLuminance(), b = surface.computeLuminance();
  return a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
}

void main() {
  for (final season in SeasonalTheme.values) {
    test('texts and icons are read on every dark surface (${season.id})', () {
      final scheme = MaterialTheme(season: season).dark().colorScheme;
      for (final surface in [
        scheme.surface,
        scheme.surfaceContainer,
        scheme.surfaceContainerLow,
        scheme.surfaceContainerHigh,
        scheme.surfaceContainerHighest,
      ]) {
        expect(_contrast(scheme.primaryInk, surface), greaterThan(4.5));
        expect(_contrast(scheme.errorInk, surface), greaterThan(4.5));
        expect(_contrast(scheme.quietInk, surface), greaterThan(3));
      }
    });

    test('nothing changes in the light theme (${season.id})', () {
      final scheme = MaterialTheme(season: season).light().colorScheme;
      expect(scheme.primaryInk, scheme.primary);
      expect(scheme.errorInk, scheme.error);
      expect(scheme.quietInk, scheme.outline);
    });
  }
}
