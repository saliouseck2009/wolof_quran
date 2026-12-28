import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/helpers/revelation_place_enum.dart';
import 'package:wolof_quran/presentation/widgets/surah_list/surah_card.dart';

void main() {
  for (final scale in [1.0, 1.3]) {
    testWidgets('no text is cut on a small phone, text x$scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SurahCard(
                  surahNumber: 3,
                  translatedName: 'La table',
                  arabicName: 'آل عمران',
                  versesLabel: '20 versets',
                  revelationLabel: 'Médinoise',
                  revelationPlace: RevelationPlaceEnum.medinan,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      for (final text in ['La table', '20 versets', 'Médinoise']) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
        expect(
          paragraph.size.width,
          closeTo(paragraph.getMaxIntrinsicWidth(double.infinity), 1),
          reason: '$text does not hold on its line',
        );
      }
    });
  }
}
