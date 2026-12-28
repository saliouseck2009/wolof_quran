import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/views/mushaf_surah_picker_page.dart';
import 'package:wolof_quran/presentation/widgets/surah_list/surah_card.dart';

void main() {
  testWidgets('a surah is under the juz it starts in', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => QuranSettingsCubit(),
        child: const MaterialApp(
          locale: Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MushafSurahPickerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    double top(Finder finder) => tester.getTopLeft(finder).dy;
    Finder surah(int number) => find.byWidgetPredicate(
      (w) => w is SurahCard && w.surahNumber == number,
    );
    // No surah starts in the second juz: Al-Baqarah covers it.
    expect(find.text('Juz 2'), findsNothing);
    expect(top(surah(2)), greaterThan(top(find.text('Juz 1'))));
    expect(top(surah(2)), lessThan(top(find.text('Juz 3'))));
    expect(top(surah(3)), greaterThan(top(find.text('Juz 3'))));
  });
}
