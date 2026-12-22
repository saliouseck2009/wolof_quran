import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Phones, small to large: screen, status bar, system bar.
const fitPhones = [
  (Size(360, 640), 24.0, 0.0),
  (Size(360, 640), 28.0, 24.0),
  (Size(375, 667), 20.0, 0.0),
  (Size(360, 780), 32.0, 24.0),
  (Size(390, 844), 47.0, 34.0),
  (Size(412, 915), 32.0, 24.0),
  (Size(430, 932), 59.0, 34.0),
];

/// The fonts of the app: those of the tests are much wider.
Future<void> loadAppFonts() async {
  for (final (family, files) in [
    ('Hafs', ['KfgqpcHafsUthmanicScriptRegular-1jGEe']),
    (
      'Poppins',
      [
        for (final weight in [
          'Regular',
          'Medium',
          'SemiBold',
          'Bold',
          'ExtraBold',
        ])
          'Poppins-$weight',
      ],
    ),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File('fonts/$file.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

void setFitPhone(WidgetTester tester, (Size, double, double) phone) {
  final (size, top, bottom) = phone;
  final insets = FakeViewPadding(top: top, bottom: bottom);
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1
    ..padding = insets
    ..viewPadding = insets;
}

/// What does not fit, for each vertical scroll view under [root].
double hiddenHeight(WidgetTester tester, Finder root) => tester
    .stateList<ScrollableState>(
      find.descendant(of: root, matching: find.byType(Scrollable)),
    )
    .where((state) => state.position.axis == Axis.vertical)
    .fold(0, (most, state) {
      final extent = state.position.maxScrollExtent;
      return extent > most ? extent : most;
    });
