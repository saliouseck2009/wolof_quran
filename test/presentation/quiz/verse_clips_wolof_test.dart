import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_sound.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_verse_card.dart';
import 'package:wolof_quran/presentation/widgets/quiz/verse_clips.dart';

import '../../support/quiz/fake_surah_sound.dart';

void main() {
  for (final whole in ['/whole/67-3.mp3', null]) {
    testWidgets(
      whole == null
          ? 'only the Wolof of the imam: it is heard, with one button'
          : 'the whole verse is heard, with two buttons',
      (tester) async {
        final clips = FakeClipPlayer();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: VerseClipChips(
                reference: '67:3',
                sound: VerseSound(whole: whole, wolof: '/wolof/67-3.mp3'),
                texts: QuizTexts.empty,
                clips: clips,
                plays: true,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(clips.played, [whole ?? '/wolof/67-3.mp3']);
        expect(
          find.byType(QuizSoundChip),
          findsNWidgets(whole == null ? 1 : 2),
        );
      },
    );
  }
}
