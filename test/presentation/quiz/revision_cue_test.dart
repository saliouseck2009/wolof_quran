import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_verse.dart';
import 'package:wolof_quran/domain/entities/quiz/recits_catalog.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_cue.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_verse_box.dart';

void main() {
  testWidgets('uncached listening revision offers reading before answering', (
    tester,
  ) async {
    final raw =
        jsonDecode(File('docs/quiz/textes/textes-quiz.json').readAsStringSync())
            as Map<String, dynamic>;
    final texts = QuizTexts({
      'audio': Map<String, String>.from(raw['audio'] as Map),
      'devine': Map<String, String>.from(raw['devine'] as Map),
      'memorisation': Map<String, String>.from(raw['memorisation'] as Map),
    });
    final item = QuizItem(
      questionId: 's114-v1',
      knowledgeKey: KnowledgeKey.devine(114, listening: true),
      game: 'devine',
      reformulated: false,
      question: 'question',
      choices: const [QuizChoice(text: '114', correct: true)],
      explanation: '',
      link: const QuizVerseRange(surah: 114, ayah: 1, ayahEnd: 1),
      hint: null,
      context: const {'mode': 'ecoute'},
    );
    var ready = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RevisionCue(
            item: item,
            texts: texts,
            onAnswerReady: (value) => ready = value,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(ready, isFalse);
    expect(find.text('Lire le verset'), findsOneWidget);
    await tester.tap(find.text('Lire le verset'));
    await tester.pumpAndSettle();
    expect(ready, isTrue);
    expect(find.byType(QuizVerseBox), findsOneWidget);
  });
}
