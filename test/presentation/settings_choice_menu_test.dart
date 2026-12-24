import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/analytics/analytics_service.dart';
import 'package:wolof_quran/core/config/app_links.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/cubits/analytics_consent_cubit.dart';
import 'package:wolof_quran/presentation/cubits/language_cubit.dart';
import 'package:wolof_quran/presentation/cubits/seasonal_theme_cubit.dart';
import 'package:wolof_quran/presentation/cubits/theme_cubit.dart';
import 'package:wolof_quran/presentation/views/settings_page.dart';
import 'package:wolof_quran/presentation/widgets/settings/settings_choice_menu_item.dart';
import 'package:wolof_quran/presentation/widgets/settings/settings_menu_item.dart';

import '../support/fake_seasonal_theme_repository.dart';

void main() {
  group('SettingsChoiceMenuItem', () {
    Future<List<String>> pumpItem(
      WidgetTester tester, {
      TextDirection direction = TextDirection.ltr,
      bool fullWidthMenu = false,
    }) async {
      final picked = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    SettingsChoiceMenuItem<String>(
                      icon: Icons.language,
                      title: 'Langue',
                      subtitle: "Changer la langue de l'application",
                      value: 'Français',
                      selected: 'fr',
                      choices: const [
                        SettingsChoice(value: 'fr', label: 'Français'),
                        SettingsChoice(
                          value: 'en',
                          label: 'English',
                          secondary: 'Anglais',
                        ),
                        SettingsChoice(
                          value: 'ar',
                          label: 'العربية',
                          secondary: 'Arabe',
                        ),
                      ],
                      onSelected: picked.add,
                      fullWidthMenu: fullWidthMenu,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      return picked;
    }

    Rect menuRect(WidgetTester tester) {
      final items = find.byType(MenuItemButton);
      return tester
          .getRect(items.first)
          .expandToInclude(tester.getRect(items.last))
          .inflate(6); // the menu padding
    }

    testWidgets('opens under the row, aligned on its end edge', (tester) async {
      await pumpItem(tester);
      await tester.tap(find.text('Langue'));
      await tester.pumpAndSettle();

      final row = tester.getRect(find.byType(SettingsMenuItem));
      final menu = menuRect(tester);
      expect(find.byType(MenuItemButton), findsNWidgets(3));
      expect(menu.width, SettingsChoiceMenuItem.menuWidth);
      expect(menu.right, moreOrLessEquals(row.right));
      expect(menu.top, moreOrLessEquals(row.bottom - 12));
    });

    testWidgets('aligns on the left edge in right-to-left', (tester) async {
      await pumpItem(tester, direction: TextDirection.rtl);
      await tester.tap(find.text('Langue'));
      await tester.pumpAndSettle();

      final row = tester.getRect(find.byType(SettingsMenuItem));
      expect(menuRect(tester).left, moreOrLessEquals(row.left));
    });

    testWidgets('a full-width menu spans the row', (tester) async {
      await pumpItem(tester, fullWidthMenu: true);
      await tester.tap(find.text('Langue'));
      await tester.pumpAndSettle();

      final row = tester.getRect(find.byType(SettingsMenuItem));
      final menu = menuRect(tester);
      expect(menu.left, moreOrLessEquals(row.left));
      expect(menu.right, moreOrLessEquals(row.right));
    });

    testWidgets('checks the current choice and shows the others names', (
      tester,
    ) async {
      await pumpItem(tester);
      await tester.tap(find.text('Langue'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(MenuItemButton, 'Français'),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );
      expect(find.text('Anglais'), findsOneWidget);
      expect(find.text('Arabe'), findsOneWidget);
    });

    testWidgets('picking a choice reports it and closes the menu', (
      tester,
    ) async {
      final picked = await pumpItem(tester);
      await tester.tap(find.text('Langue'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(picked, ['en']);
      expect(find.byType(MenuItemButton), findsNothing);
    });
  });

  group('SettingsPage', () {
    Future<(LanguageCubit, ThemeCubit)> pumpPage(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final languageCubit = LanguageCubit();
      final themeCubit = ThemeCubit();
      final seasonalThemeCubit = SeasonalThemeCubit(
        repository: FakeSeasonalThemeRepository(),
      );
      final consentCubit = AnalyticsConsentCubit(
        prefs: await SharedPreferences.getInstance(),
        service: const NoopAnalyticsService(),
      );
      addTearDown(consentCubit.close);
      addTearDown(languageCubit.close);
      addTearDown(themeCubit.close);
      addTearDown(seasonalThemeCubit.close);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: languageCubit),
            BlocProvider.value(value: themeCubit),
            BlocProvider.value(value: seasonalThemeCubit),
            BlocProvider.value(value: consentCubit),
          ],
          child: MaterialApp(
            locale: const Locale('fr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const SettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (languageCubit, themeCubit);
    }

    testWidgets('the theme menu changes the theme', (tester) async {
      final (_, themeCubit) = await pumpPage(tester);

      await tester.tap(find.text('Thème'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      await tester.tap(find.widgetWithText(MenuItemButton, 'Sombre'));
      await tester.pumpAndSettle();

      expect(themeCubit.state, ThemeMode.dark);
      expect(find.byType(MenuItemButton), findsNothing);
      expect(find.text('Sombre'), findsOneWidget); // the row value
    });

    testWidgets('the language menu changes the language', (tester) async {
      final (languageCubit, _) = await pumpPage(tester);

      await tester.tap(find.text('Langue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(languageCubit.state.languageCode, 'en');
    });

    testWidgets('shares the link to download the app', (tester) async {
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      final calls = <MethodCall>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return '';
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await pumpPage(tester);

      final row = find.widgetWithText(
        SettingsMenuItem,
        "Partager l'application",
      );
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pump();

      final shared = Map<String, Object?>.from(calls.single.arguments as Map);
      expect(calls.single.method, 'share');
      expect(shared['text'], contains('Coran Wolof'));
      expect(shared['text'], endsWith('\n\n${AppLinks.downloadPageUrl}'));
      // Without the position of the row, the sheet does not open on iPad.
      final rect = tester.getRect(row);
      expect(shared['originX'], rect.left);
      expect(shared['originY'], rect.top);
      expect(shared['originWidth'], rect.width);
      expect(shared['originHeight'], rect.height);
    });

    testWidgets('the menu fits with enlarged text', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 800 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpPage(tester);
      await tester.tap(find.text('Langue'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(MenuItemButton), findsNWidgets(3));
    });
  });
}
