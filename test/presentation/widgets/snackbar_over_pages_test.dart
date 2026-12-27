import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/widgets/snackbar.dart';

void main() {
  testWidgets('a message sent before the first page waits for it', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(const SizedBox());
    CustomSnackbar.showOverPages(
      navigator,
      (localizations) => localizations.reciterNoLongerAvailable('Basfar'),
    );
    await tester.pump(const Duration(seconds: 1));

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: Text('home')),
      ),
    );
    expect(find.textContaining('Basfar'), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Basfar'), findsOneWidget);

    // Then it goes.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.textContaining('Basfar'), findsNothing);
  });
}
