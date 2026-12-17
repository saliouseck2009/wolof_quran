import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/quiz/quiz_clock.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_devine_local_data_source.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_progress_local_data_source.dart';
import 'package:wolof_quran/data/repositories/quiz/devine_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_progress_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_rules_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_texts_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_game_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/start_devine_usecase.dart';

import '../../../support/quiz/installed_dist.dart';
import '../../../support/quiz/test_database.dart';

void main() {
  test(
    'creates and resumes a frozen Devine session; error makes a review card',
    () async {
      final dist = await InstalledDist.create(
        packIds: ['regles', 'textes', 'devine'],
      );
      final db = await TestDatabase.open();
      addTearDown(() async {
        await db.dispose();
        await dist.dispose();
      });
      final clock = QuizClock(clock: Clock(() => DateTime(2026, 12, 17, 10)));
      final progress = QuizProgressRepositoryImpl(
        QuizProgressLocalDataSource(() async => db.db),
        clock,
      );
      final seen = QuizDevineLocalDataSource(db.db);
      final start = StartDevineUseCase(
        devine: DevineRepositoryImpl(dist.store),
        rules: QuizRulesRepositoryImpl(dist.store),
        texts: QuizTextsRepositoryImpl(dist.store),
        progress: progress,
        clock: clock,
        random: Random(7),
      );
      final session = await start(
        listening: true,
        level: 'facile',
        playedExcerptIds: await seen.playedExcerptIds('ecoute'),
      );
      expect(session.kind, QuizSessionKind.devine);
      expect(session.items, hasLength(10));
      expect(session.params.sendsToRevision, true);
      expect(
        session.items.first.question,
        'De quelle sourate vient cet extrait ?',
      );
      expect(
        session.items.map((item) => item.link.surah).toSet(),
        hasLength(10),
      );
      expect(
        session.items.every(
          (item) => item.knowledgeKey.value.endsWith(':ecoute'),
        ),
        true,
      );

      final resumed = await start(
        listening: true,
        level: 'moyen',
        playedExcerptIds: const {},
      );
      expect(resumed.id, session.id);

      final item = session.items.first;
      final wrong = item.choices.indexWhere((choice) => !choice.correct);
      await RecordAnswerUseCase(progress, clock)(
        sessionId: session.id,
        entry: session.current!,
        chosenIndex: wrong,
      );
      expect(await seen.playedExcerptIds('ecoute'), contains(item.questionId));
      expect(await progress.dueCards(clock.today().addDays(1)), hasLength(1));
    },
  );
}
