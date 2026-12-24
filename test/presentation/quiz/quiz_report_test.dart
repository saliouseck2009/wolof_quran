import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wolof_quran/domain/entities/quiz/mastery.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_report_button.dart';

import '../../support/quiz/quiz_game_harness.dart';

/// « Signaler une erreur »: the e-mail it opens, and what happens on a phone
/// without a mail application.
void main() {
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');
  late QuizItem item;
  late QuizTexts texts;

  /// Shows the button and taps it. Returns the links opened and the text
  /// copied.
  Future<(List<Uri>, String?)> report(
    WidgetTester tester, {
    required Object? Function() mail,
  }) async {
    final opened = <Uri>[];
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(launcher, (call) async {
      if (call.method != 'launch') return null;
      opened.add(Uri.parse((call.arguments as Map)['url'] as String));
      return mail();
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(launcher, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    PackageInfo.setMockInitialValues(
      appName: 'Coran Wolof',
      packageName: 'app',
      version: '1.5.0',
      buildNumber: '42',
      buildSignature: '',
    );
    await tester.runAsync(() async {
      final h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates'],
      );
      item = await h.numberItems.choose(67, MasteryDirection.forward);
      texts = await h.textsRepository.texts();
      await h.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuizReportButton(
            item: item,
            contentVersion: '20261224-abcd',
            texts: texts,
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('quiz-report'))).height,
      greaterThanOrEqualTo(48),
    );
    await tester.tap(find.text('Signaler une erreur'));
    await tester.pumpAndSettle();
    return (opened, copied);
  }

  testWidgets('opens an e-mail that names the question', (tester) async {
    final (opened, copied) = await report(tester, mail: () => true);
    final uri = opened.single;
    expect((uri.scheme, uri.path), ('mailto', 'saliouseck2009@gmail.com'));
    // A « + » would be shown as it is by the mail applications.
    expect(uri.query, isNot(contains('+')));
    final fields = {
      for (final part in uri.query.split('&'))
        part.split('=').first: Uri.decodeComponent(part.split('=').last),
    };
    expect(fields.keys, ['subject', 'body']);
    expect(fields['subject'], 'Quiz · erreur dans la question numero:67:A');
    for (final part in [
      'numero:67:A',
      '67:1',
      item.question,
      'Réponse attendue : 67',
      '20261224-abcd',
      '1.5.0+42',
    ]) {
      expect(fields['body'], contains(part));
    }
    expect(fields['body'], startsWith('Écris ici'));
    expect(copied, isNull);
  });

  for (final (name, mail) in [
    ('refused', () => false),
    ('failed', () => throw PlatformException(code: 'ACTIVITY_NOT_FOUND')),
  ]) {
    testWidgets('no mail application ($name): the report is copied', (
      tester,
    ) async {
      final (_, copied) = await report(tester, mail: mail);
      expect(copied, contains('numero:67:A'));
      expect(copied, contains(item.question));
      expect(find.textContaining('Le signalement est copié'), findsOneWidget);
      expect(find.textContaining('saliouseck2009@gmail.com'), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
    });
  }
}
