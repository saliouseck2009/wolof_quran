import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/cubits/analytics_consent_cubit.dart';
import 'package:wolof_quran/presentation/widgets/analytics/analytics_consent_prompt.dart';
import 'package:wolof_quran/presentation/widgets/settings/analytics_settings_item.dart';

import '../../support/recording_analytics_service.dart';

void main() {
  late RecordingAnalyticsService sent;
  setUp(() => sent = RecordingAnalyticsService());

  Future<AnalyticsConsentCubit> open(
    WidgetTester tester, {
    Map<String, Object> saved = const {},
    String locale = 'fr',
    double textScale = 1,
  }) async {
    SharedPreferences.setMockInitialValues(saved);
    final cubit = AnalyticsConsentCubit(
      prefs: await SharedPreferences.getInstance(),
      service: sent,
    );
    addTearDown(cubit.close);
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: AnalyticsConsentPrompt(
          navigatorKey: key,
          child: MaterialApp(
            navigatorKey: key,
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: const Scaffold(
              body: SingleChildScrollView(child: AnalyticsSettingsItem()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  testWidgets('nothing is sent before an answer', (tester) async {
    final cubit = await open(tester);
    expect(find.text("J'accepte"), findsOneWidget);
    expect(cubit.state, AnalyticsConsent.undecided);
    expect(sent.switches, isEmpty);

    // Closed without an answer: asked again at the next launch.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(cubit.state, AnalyticsConsent.undecided);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(AnalyticsConsentCubit.storageKey), isFalse);
  });

  testWidgets('the yes stands out, the no stays as large', (tester) async {
    await open(tester);
    final yes = find.widgetWithText(FilledButton, "J'accepte");
    final no = find.widgetWithText(OutlinedButton, 'Je refuse');
    expect(yes, findsOneWidget);
    expect(no, findsOneWidget);
    expect(tester.getSize(no), tester.getSize(yes));
  });

  testWidgets('agreeing starts the statistics and is remembered', (
    tester,
  ) async {
    final cubit = await open(tester);
    await tester.ensureVisible(find.text("J'accepte"));
    await tester.tap(find.text("J'accepte"));
    await tester.pumpAndSettle();
    expect(cubit.state, AnalyticsConsent.granted);
    expect(sent.switches, [true]);
    expect(find.text("J'accepte"), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(AnalyticsConsentCubit.storageKey), isTrue);
  });

  testWidgets('a refusal is remembered and not asked again', (tester) async {
    final cubit = await open(
      tester,
      saved: {AnalyticsConsentCubit.storageKey: false},
    );
    expect(find.text('Je refuse'), findsNothing);
    expect(cubit.state, AnalyticsConsent.denied);
    expect(sent.switches, isEmpty);
  });

  testWidgets('the settings switch withdraws the agreement', (tester) async {
    final cubit = await open(
      tester,
      saved: {AnalyticsConsentCubit.storageKey: true},
    );
    expect(sent.switches, [true]);
    expect(
      tester.getSemantics(find.byType(AnalyticsSettingsItem)),
      isSemantics(
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.byType(AnalyticsSettingsItem));
    await tester.pumpAndSettle();
    expect(cubit.state, AnalyticsConsent.denied);
    expect(sent.switches, [true, false]);
  });

  for (final locale in ['fr', 'en', 'ar']) {
    testWidgets('fits a small screen with large text ($locale)', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, locale: locale, textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }
}
