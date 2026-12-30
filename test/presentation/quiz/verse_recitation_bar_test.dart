import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_wave.dart';
import 'package:wolof_quran/presentation/widgets/quiz/verse_sound_bar.dart';

import '../../support/reminders/reminder_fakes.dart';

void main() {
  final recitation = find.byKey(const ValueKey('recitation:113:2'));
  final tafsir = find.byKey(const ValueKey('tafsir:113:2'));

  Future<void> open(WidgetTester tester, FakeReminderAudio audio) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VerseRecitationBar(
            surah: 113,
            ayah: 2,
            texts: QuizTexts.empty,
            audio: audio,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('a verse is recited at a touch, and stopped at the next one', (
    tester,
  ) async {
    final audio = FakeReminderAudio();
    await open(tester, audio);
    expect(audio.recitations, isEmpty);
    expect(tafsir, findsOneWidget);

    await tester.tap(recitation);
    audio.heard.value = 0.6;
    await tester.pump();
    expect(audio.recitations, ['113:2-2']);
    expect(tester.widget<QuizWave>(find.byType(QuizWave)).progress, 0.6);

    await tester.tap(recitation);
    await tester.pump();
    expect(audio.playing.value, isNull);
    expect(tester.widget<QuizWave>(find.byType(QuizWave)).progress, 0);
  });

  testWidgets('no tafsir button when its surah is not downloaded', (
    tester,
  ) async {
    await open(tester, FakeReminderAudio(tafsirDownloaded: false));
    expect(recitation, findsOneWidget);
    expect(tafsir, findsNothing);
  });

  testWidgets('a recitation that cannot be heard says so', (tester) async {
    await open(tester, FakeReminderAudio(recitationOk: false));
    await tester.tap(recitation);
    await tester.pump();
    expect(find.byType(SnackBar), findsOneWidget);
  });
}
