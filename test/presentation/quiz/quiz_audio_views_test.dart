import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_audio_views.dart';

void main() {
  late QuizTexts texts;
  setUpAll(() {
    final json =
        jsonDecode(File('docs/quiz/textes/textes-quiz.json').readAsStringSync())
            as Map<String, dynamic>;
    texts = QuizTexts({
      'audio': Map<String, String>.from(json['audio'] as Map),
    });
  });

  testWidgets('preparation keeps reading available while audio downloads', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var started = false;
    var read = false;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: QuizAudioPrepPage(
            texts: texts,
            excerptCount: 10,
            downloadedBytes: 1024 * 1024,
            totalBytes: 2 * 1024 * 1024,
            isWifi: true,
            ready: false,
            onStart: () => started = true,
            onRead: () => read = true,
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('1.0 / 2.0 Mo'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('1.0 / 2.0 Mo'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Commencer · bientôt prêt'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Commencer · bientôt prêt'));
    expect(started, isFalse);
    await tester.scrollUntilVisible(
      find.text('Jouer en silence en attendant'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Jouer en silence en attendant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jouer en silence en attendant'));
    expect(read, isTrue);
  });

  testWidgets('reading mode requires an explicit choice', (tester) async {
    bool? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  chosen = await showContinueReadingOffer(context, texts),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(chosen, isNull);
    await tester.tap(find.text('Continuer en lecture'));
    await tester.pumpAndSettle();
    expect(chosen, isTrue);
  });
}
