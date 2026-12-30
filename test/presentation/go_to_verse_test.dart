import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/cubits/search_cubit.dart';
import 'package:wolof_quran/presentation/cubits/surah_list_cubit.dart';
import 'package:wolof_quran/presentation/widgets/go_to_verse_dialog.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('fr'),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('SearchCubit references', () {
    Future<SearchLoaded> search(String query) async {
      final cubit = SearchCubit();
      addTearDown(cubit.close);
      cubit.searchWords(query);
      final state = await cubit.stream.firstWhere(
        (state) => state is SearchLoaded || state is SearchError,
      );
      return state as SearchLoaded;
    }

    test('a verse reference gives that verse as the only result', () async {
      for (final query in ['114:2', 'nas 2']) {
        final state = await search(query);
        expect(state.reference, isNull, reason: query);
        expect(state.totalOccurrences, 0, reason: query);
        expect(state.results, hasLength(1), reason: query);
        final verse = state.results.single;
        expect((verse.surahNumber, verse.verseNumber), (114, 2));
        expect(verse.arabicText, isNotEmpty);
        expect(verse.translation, isNotEmpty);
      }
    });

    test('a surah name alone gives a surah shortcut', () async {
      final state = await search('Al Kahf');
      expect(state.reference?.surahNumber, 18);
      expect(state.reference?.surahNameTranslated, 'La caverne');
    });

    test('ordinary words give no shortcut', () async {
      final state = await search('patience');
      expect(state.reference, isNull);
      expect(state.results, isNotEmpty);
    });
  });

  group('SurahListCubit references', () {
    Future<SurahListLoaded> loaded() async {
      final cubit = SurahListCubit();
      addTearDown(cubit.close);
      cubit.initialize();
      await cubit.stream.firstWhere((state) => state is SurahListLoaded);
      return cubit.state as SurahListLoaded;
    }

    test('a verse reference keeps only its surah and the verse', () async {
      final cubit = SurahListCubit();
      addTearDown(cubit.close);
      cubit.initialize();
      await cubit.stream.firstWhere((state) => state is SurahListLoaded);

      cubit.searchSurahs('kahf 10');
      var state = cubit.state as SurahListLoaded;
      expect(state.filteredSurahs, [18]);
      expect(state.targetVerse, 10);

      cubit.searchSurahs('kahf');
      state = cubit.state as SurahListLoaded;
      expect(state.filteredSurahs, contains(18));
      expect(state.targetVerse, isNull);
    });

    test('a plain search is unchanged', () async {
      expect((await loaded()).filteredSurahs, hasLength(114));
    });
  });

  group('go-to-verse dialog', () {
    /// Opens the dialog for [surah]; the verse picked lands in the list.
    Future<List<int?>> open(WidgetTester tester, int surah) async {
      final picked = <int?>[];
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => picked.add(
                await showGoToVerseDialog(context, surahNumber: surah),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return picked;
    }

    testWidgets('returns the verse typed', (tester) async {
      final picked = await open(tester, 2);

      expect(find.text('Numéro du verset (1 à 286)'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '255');
      await tester.tap(find.text('Aller'));
      await tester.pumpAndSettle();

      expect(picked, [255]);
    });

    testWidgets('refuses a verse the surah does not have', (tester) async {
      final picked = await open(tester, 1);
      await tester.enterText(find.byType(TextField), '8');
      await tester.tap(find.text('Aller'));
      await tester.pumpAndSettle();

      expect(find.text('Saisissez un numéro entre 1 et 7'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(picked, isEmpty);
    });

    testWidgets('asks for a page of the Mushaf the same way', (tester) async {
      final picked = <int?>[];
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  picked.add(await showGoToPageDialog(context)),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Aller à la page'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '605');
      await tester.tap(find.text('Aller'));
      await tester.pumpAndSettle();
      expect(find.text('Saisissez un numéro entre 1 et 604'), findsOneWidget);

      // From the keyboard, which stays there to correct the number.
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);

      await tester.enterText(find.byType(TextField), '604');
      await tester.tap(find.text('Aller'));
      await tester.pumpAndSettle();
      expect(picked, [604]);
    });

    testWidgets('returns nothing when cancelled', (tester) async {
      final picked = await open(tester, 2);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();

      expect(picked, [null]);
    });
  });
}
