import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/corrected_audio_data_source.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/widgets/corrected_audio_notice.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    List<int> surahs, {
    String language = 'fr',
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  CorrectedAudioBanner(
                    corrections: [
                      for (final surah in surahs)
                        CorrectedAudioDataSource.correctionOf(
                          'imamsarr',
                          surah,
                        )!,
                    ],
                    onUpdate: () {},
                    onLater: () {},
                  ),
                  CorrectedAudioMark(
                    correction: CorrectedAudioDataSource.correctionOf(
                      'imamsarr',
                      surahs.first,
                    )!,
                    onUpdate: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  const reason = "certains versets n'étaient pas à leur place.";

  testWidgets('names the surahs, up to three', (tester) async {
    await pump(tester, [17]);
    expect(
      find.text("L'audio de la sourate Al Isra' a été corrigé : $reason"),
      findsOneWidget,
    );
    expect(find.text('Mettre à jour (31 Mo)'), findsOneWidget);
    expect(find.text('Audio corrigé · Mettre à jour (31 Mo)'), findsOneWidget);

    await pump(tester, [17, 19]);
    expect(
      find.text(
        "L'audio des sourates Al Isra' et Maryam a été corrigé : $reason",
      ),
      findsOneWidget,
    );

    await pump(tester, [17, 19, 35]);
    expect(
      find.text(
        "L'audio des sourates Al Isra', Maryam et Fatir a été corrigé : "
        '$reason',
      ),
      findsOneWidget,
    );
    expect(find.text('Mettre à jour (64 Mo)'), findsOneWidget);
  });

  testWidgets('counts the surahs after the third', (tester) async {
    await pump(tester, [17, 19, 35, 46]);
    expect(
      find.text(
        "L'audio des sourates Al Isra', Maryam, Fatir et d'une autre a été "
        'corrigé : $reason',
      ),
      findsOneWidget,
    );

    await pump(tester, [17, 19, 35, 46, 55, 83]);
    expect(find.textContaining('Fatir et de 3 autres a été'), findsOneWidget);
  });

  testWidgets('in English and in Arabic', (tester) async {
    await pump(tester, [17, 19], language: 'en');
    expect(
      find.text(
        "The audio of surahs Al Isra' and Maryam has been corrected: some "
        'verses were not in their place.',
      ),
      findsOneWidget,
    );

    await pump(tester, [17, 19], language: 'ar');
    await tester.pumpAndSettle();
    expect(find.textContaining('تم تصحيح صوت السور'), findsOneWidget);
    expect(find.textContaining('Maryam'), findsNothing);
  });

  testWidgets('has a text style on a page without Scaffold', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SingleChildScrollView(
          child: CorrectedAudioBanner(
            corrections: [
              CorrectedAudioDataSource.correctionOf('imamsarr', 17)!,
            ],
            onUpdate: () {},
            onLater: () {},
          ),
        ),
      ),
    );

    final message = tester.widget<RichText>(
      find.descendant(
        of: find.textContaining("L'audio de la sourate"),
        matching: find.byType(RichText),
      ),
    );
    final theme = Theme.of(tester.element(find.byType(CorrectedAudioBanner)));
    expect(message.text.style!.fontSize, theme.textTheme.bodyMedium!.fontSize);
    expect(message.text.style!.decoration, isNot(TextDecoration.underline));
  });

  testWidgets('fits a small phone with a large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final language in ['fr', 'en', 'ar']) {
      await pump(
        tester,
        [9, 11, 17, 19, 26, 28, 29, 35, 46, 55, 83, 85],
        language: language,
        textScale: 2,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: language);
    }
  });
}
