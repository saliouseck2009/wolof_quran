import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/config/contact.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/views/privacy_policy_page.dart';

import '../support/quiz/fit_phones.dart';

/// The privacy policy: the stores read the page online, people read this one.
/// Both must say the same.
void main() {
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');

  Future<void> open(WidgetTester tester, String language) async {
    setFitPhone(tester, fitPhones.first);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const PrivacyPolicyPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The words of the page online in one language, without its marks.
  String online(String language) {
    final page = File('docs/confidentialite/index.html').readAsStringSync();
    return RegExp('<article lang="$language".*?</article>', dotAll: true)
        .firstMatch(page)![0]!
        .replaceAll(RegExp('<[^>]+>'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  for (final language in ['fr', 'en', 'ar']) {
    testWidgets('says the same as the page online ($language)', (tester) async {
      await open(tester, language);
      expect(tester.takeException(), isNull);

      final l10n = lookupAppLocalizations(Locale(language));
      final page = online(language);
      for (final body in [
        l10n.privacyPolicyLocalDataBody,
        l10n.privacyPolicyInternetBody,
        l10n.privacyPolicyAnalyticsBody,
        l10n.privacyPolicyRetentionBody(contactEmail),
        l10n.privacyPolicyMessagesBody,
        l10n.privacyPolicyPermissionsBody,
        l10n.privacyPolicyThirdPartyBody,
        l10n.privacyPolicyChildrenBody,
      ]) {
        expect(find.text(body), findsOneWidget);
        for (final line in body.split('\n').where((line) => line.isNotEmpty)) {
          expect(page, contains(line.replaceFirst('- ', '')));
        }
      }
    });

    testWidgets('opens the page online in $language', (tester) async {
      final opened = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(launcher, (call) async {
        if (call.method == 'launch') {
          opened.add((call.arguments as Map)['url'] as String);
        }
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));

      await open(tester, language);
      final link = find.text(
        lookupAppLocalizations(Locale(language)).privacyPolicyOnlineVersion,
      );
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(opened, [
        'https://saliouseck2009.github.io/wolof_quran/confidentialite/'
            '?lang=$language',
      ]);
    });
  }
}
