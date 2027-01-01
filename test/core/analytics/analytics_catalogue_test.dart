import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';

/// A number that is not described is a number nobody can read.
void main() {
  final catalogue = File('docs/analytics.md').readAsStringSync();

  test('every event is described', () {
    final source = File(
      'lib/core/analytics/analytics_events.dart',
    ).readAsStringSync();
    final names = [
      for (final match in RegExp(
        r"static const \w+ = '(\w+)'",
      ).allMatches(source))
        match[1]!,
    ];
    expect(names.length, greaterThan(20));
    for (final name in names) {
      // « audio_download_start / _success / _fail » share a line.
      final described =
          catalogue.contains('`$name`') ||
          (name.startsWith('audio_download_') &&
              catalogue.contains('`_${name.split('_').last}`'));
      expect(described, isTrue, reason: name);
    }
  });

  test('every game is described', () {
    for (final kind in QuizSessionKind.values) {
      expect(catalogue, contains('`${kind.storageName}`'));
    }
  });
}
