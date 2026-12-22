import 'dart:convert';

import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/datasources/daily_activity_local_data_source.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:wolof_quran/data/repositories/quiz/duel_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_facts_catalog.dart';
import 'package:wolof_quran/domain/repositories/quiz/duel_repository.dart';

import 'quiz_game_harness.dart';

/// Rows of a long use of the quiz, written straight in the database.
extension PerformanceSeed on QuizGameHarness {
  static int _next = 0;

  Future<void> readPage([LocalDate? day]) => DailyActivityLocalDataSource(
    () async => database.db,
  ).addReadingPage(day ?? clock.today());

  Future<void> seedDay(LocalDate day) => readPage(day);

  Future<void> saveDuel({required bool won}) =>
      seedDuel(scores: won ? (30, 10) : (10, 30));

  Future<void> seedDuel({required (int, int) scores}) =>
      DuelRepositoryImpl(() async => database.db).save(
        DuelRecord(
          id: 'duel-${_next++}',
          playedAt: now,
          localDate: clock.today(),
          theme: 'recits',
          questionCount: 5,
          scores: scores,
          correct: (scores.$1 ~/ 10, scores.$2 ~/ 10),
        ),
      );

  Future<void> seedAnswers(
    LocalDate day,
    int count, {
    String game = 'recits',
    String outcome = 'alone',
    String Function(int i)? key,
  }) async {
    final session = 'seed-${_next++}';
    final batch = database.db.batch();
    for (var i = 0; i < count; i++) {
      batch.insert(QuizSchema.answers, {
        'session_id': session,
        'item_index': i,
        'attempt': 1,
        'question_id': 'q$i',
        'knowledge_key': key?.call(i) ?? 'recit:$session-$i',
        'game': game,
        'outcome': outcome,
        'help_json': '{}',
        'chosen_index': 0,
        'answered_at': day.toDateTime().millisecondsSinceEpoch,
        'local_date': day.toIso(),
      });
    }
    await batch.commit(noResult: true);
  }

  Future<void> seedCards(
    int count, {
    bool mastered = true,
    int from = 0,
  }) async {
    for (var i = from; i < from + count; i++) {
      await database.db.insert(QuizSchema.reviewCards, {
        'knowledge_key': 'recit:seed-$i',
        'game': 'recits',
        'step_index': 3,
        'due_date': '2099-01-01',
        'mastered': mastered ? 1 : 0,
        'created_at': 0,
        'updated_at': 0,
      });
    }
  }

  /// A finished challenge with [score] right answers.
  Future<void> seedChallenge(int score, {String mode = '3_vies'}) =>
      database.db.insert(QuizSchema.sessions, {
        'id': 'challenge-${_next++}',
        'kind': 'defi',
        'ref': mode,
        'content_version': 'seed',
        'rules_json': '{}',
        'params_json': '{}',
        'items_json': '[]',
        'queue_json': '[]',
        'status': 'completed',
        'result_json': jsonEncode({
          'alone': score,
          'with_help': 0,
          'to_review': 0,
        }),
        'created_at': 0,
        'updated_at': 0,
        'completed_at': 0,
      });

  /// Every fact of the surahs [from] to [to] found.
  Future<void> seedSurahs(int from, int to) async {
    final SurahFactsCatalog catalog = (await surahFacts.catalog())!;
    final keys = [
      for (var surah = from; surah <= to; surah++)
        for (final kind in catalog.kindsOf(surah)) kind.key(surah).value,
    ];
    await seedAnswers(
      clock.today(),
      keys.length,
      game: 'sourates',
      key: (i) => keys[i],
    );
  }
}
