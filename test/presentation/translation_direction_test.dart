import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/data/repositories/mushaf_repository.dart';
import 'package:wolof_quran/domain/repositories/bookmark_repository.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/blocs/mushaf/mushaf_bloc.dart';
import 'package:wolof_quran/presentation/cubits/bookmark_cubit.dart';
import 'package:wolof_quran/presentation/cubits/daily_inspiration_cubit.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/widgets/ayah_card.dart';
import 'package:wolof_quran/presentation/widgets/daily_inspiration_card.dart';
import 'package:wolof_quran/presentation/widgets/mushaf/mushaf_verse_actions_sheet.dart';

class _FixedVerseCubit extends DailyInspirationCubit {
  void show(DailyInspirationState state) => emit(state);
}

class _NoBookmarks extends Fake implements BookmarkRepository {}

class _NoSettings extends Fake implements MushafRepository {}

/// With the app in Arabic, a French or English translation still reads from
/// the left: its full stop comes after its last word, not before it.
void main() {
  const surah = 1, verse = 2;

  String translationOf(quran.Translation translation) =>
      quran.getVerseTranslation(surah, verse, translation: translation);

  Future<void> pumpInArabic(WidgetTester tester, Widget child) async {
    final settings = QuranSettingsCubit();
    final bookmarks = BookmarkCubit(_NoBookmarks());
    final mushaf = MushafBloc(_NoSettings());
    addTearDown(settings.close);
    addTearDown(bookmarks.close);
    addTearDown(mushaf.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: settings),
          BlocProvider.value(value: bookmarks),
          BlocProvider.value(value: mushaf),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pump();
    expect(
      Directionality.of(tester.element(find.byType(Scaffold))),
      TextDirection.rtl,
    );
  }

  /// Where the characters of [text] are drawn, from the left.
  double leftOf(WidgetTester tester, String text, int index) {
    final selection = TextSelection(baseOffset: index, extentOffset: index + 1);
    final editable = find.descendant(
      of: find.widgetWithText(SelectableText, text),
      matching: find.byType(EditableText),
    );
    if (editable.evaluate().isNotEmpty) {
      return tester
          .state<EditableTextState>(editable)
          .renderEditable
          .getBoxesForSelection(selection)
          .single
          .left;
    }
    return tester
        .renderObject<RenderParagraph>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        )
        .getBoxesForSelection(selection)
        .single
        .left;
  }

  void expectReadFromTheLeft(WidgetTester tester, String text) {
    final last = text.length - 1;
    expect(
      leftOf(tester, text, last),
      greaterThan(leftOf(tester, text, last - 1)),
      reason: 'the last mark of « $text » is on the wrong side',
    );
    expect(leftOf(tester, text, 0), lessThan(leftOf(tester, text, 1)));
  }

  for (final translation in [
    quran.Translation.frHamidullah,
    quran.Translation.enSaheeh,
  ]) {
    group(translation.name, () {
      final text = translationOf(translation);

      testWidgets('on the card of a verse', (tester) async {
        await pumpInArabic(
          tester,
          AyahCard(
            verseNumber: verse,
            arabicText: quran.getVerse(surah, verse),
            translationSource: translation.name,
            translation: text,
          ),
        );
        expectReadFromTheLeft(tester, text);
      });

      testWidgets('on the verse of the day', (tester) async {
        final day = _FixedVerseCubit();
        addTearDown(day.close);
        await pumpInArabic(
          tester,
          BlocProvider<DailyInspirationCubit>.value(
            value: day,
            child: const SingleChildScrollView(child: DailyInspirationCard()),
          ),
        );
        day.show(
          DailyInspirationLoaded(
            surahNumber: surah,
            verseNumber: verse,
            arabicText: quran.getVerse(surah, verse),
            translation: text,
            surahName: quran.getSurahName(surah),
            currentTranslation: translation,
            isExpanded: false,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expectReadFromTheLeft(tester, text);
      });
    });
  }

  testWidgets('on the sheet of a verse in the Mushaf', (tester) async {
    await pumpInArabic(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => MushafVerseActionsSheet.show(
            context,
            surahNumber: surah,
            verseNumber: verse,
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final shown = tester
        .widget<SelectableText>(find.byType(SelectableText).first)
        .data!;
    expect(shown, translationOf(quran.Translation.frHamidullah));
    expectReadFromTheLeft(tester, shown);
  });
}
