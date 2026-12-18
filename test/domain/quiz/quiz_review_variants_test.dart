import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:wolof_quran/data/repositories/quiz/devine_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/epreuve_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_texts_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/devine_catalog.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_game_usecases.dart';

import '../../support/quiz/quiz_game_harness.dart';

void main() {
  test('Devine and Epreuve cards join revision and survive a resume', () async {
    final h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'devine', 'audio', 'epreuve'],
    );
    addTearDown(h.dispose);
    final devine = DevineRepositoryImpl(h.dist.store);
    final epreuve = EpreuveRepositoryImpl(h.dist.store);
    final texts = QuizTextsRepositoryImpl(h.dist.store);
    final catalog = await devine.catalog();
    final excerpt = catalog.excerpts.firstWhere(isReadableDevineExcerpt);
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final key in [
      KnowledgeKey.devine(excerpt.surah, listening: false),
      KnowledgeKey.epreuve(1, 1, 'A'),
    ]) {
      await h.database.db.insert(QuizSchema.reviewCards, {
        'knowledge_key': key.value,
        'game': key.game,
        'step_index': 0,
        'due_date': '2026-12-14',
        'mastered': 0,
        'last_question_id': key.game == 'devine' ? excerpt.id : null,
        'lapses': 1,
        'created_at': now,
        'updated_at': now,
      });
    }
    final start = StartRevisionUseCase(
      h.recits,
      h.rules,
      h.progress,
      h.clock,
      devine: devine,
      epreuve: epreuve,
      texts: texts,
      random: Random(7),
    );
    final session = await start();
    expect(session, isNotNull);
    expect(session!.items.map((item) => item.game).toSet(), {
      'devine',
      'epreuve',
    });
    final guessed = session.items.firstWhere((item) => item.game == 'devine');
    expect(guessed.knowledgeKey.value, 'devine:${excerpt.surah}:lecture');
    expect(guessed.choices.length, 3);
    expect(guessed.choices.where((choice) => choice.correct).length, 1);
    final verse = session.items.firstWhere((item) => item.game == 'epreuve');
    expect(verse.context['lead_is_arabic'], 'true');
    expect(verse.choices.where((choice) => choice.correct).length, 1);
    expect((await start())!.items.length, 2);
  });
}
