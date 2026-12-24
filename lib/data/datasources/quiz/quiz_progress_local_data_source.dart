import 'dart:math' as math;
import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/reading/local_date.dart';
import '../../../domain/entities/quiz/mastery.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import '../../../domain/entities/quiz/progress/knowledge_key.dart';
import '../../../domain/entities/quiz/progress/review_card.dart';
import '../../../domain/entities/quiz/progress/review_scheduler.dart';
import '../../../domain/entities/quiz/progress/round_rules.dart';
import '../../../domain/entities/quiz/quiz_rules.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/entities/quiz/surah_test.dart';
import '../../../domain/repositories/quiz/quiz_progress_repository.dart';
import '../../models/quiz/quiz_session_model.dart';
import 'quiz_mastery_rows.dart';
import 'quiz_schema.dart';

/// The quiz progress in sqflite. Every answer goes through
/// [recordAnswer], one transaction.
class QuizProgressLocalDataSource {
  final Future<Database> Function() _database;

  QuizProgressLocalDataSource(this._database);

  Future<QuizSession?> inProgress(QuizSessionKind kind, String ref) async {
    final db = await _database();
    final rows = await db.query(
      QuizSchema.sessions,
      where: 'kind = ? AND ref = ? AND status = ?',
      whereArgs: [
        kind.storageName,
        ref,
        QuizSessionStatus.inProgress.storageName,
      ],
      limit: 1,
    );
    return rows.isEmpty ? null : _load(db, rows.single);
  }

  Future<List<QuizSession>> inProgressSessions(QuizSessionKind kind) async {
    final db = await _database();
    final rows = await db.query(
      QuizSchema.sessions,
      where: 'kind = ? AND status = ?',
      whereArgs: [kind.storageName, QuizSessionStatus.inProgress.storageName],
    );
    return [for (final row in rows) await _load(db, row)];
  }

  Future<QuizSession> createSession(QuizSession session) async {
    final db = await _database();
    if (session.kind.masteryStage != null) await _lightenMasteryGames(db);
    try {
      await db.insert(QuizSchema.sessions, QuizSessionModel.toRow(session));
      return session;
    } on DatabaseException catch (e) {
      // Another game of the same round is in progress: resume it.
      if (!e.isUniqueConstraintError()) rethrow;
      final existing = await inProgress(session.kind, session.ref);
      if (existing == null) rethrow;
      return existing;
    }
  }

  /// The path takes thousands of games, and a backup of the phone holds
  /// 25 MB: the finished ones keep their result, not their questions.
  static Future<void> _lightenMasteryGames(DatabaseExecutor db) async {
    final kinds = [
      for (final stage in MasteryStage.values)
        QuizSessionKind.ofMastery(stage).storageName,
    ];
    await db.update(
      QuizSchema.sessions,
      {'items_json': '[]', 'queue_json': '[]', 'context_json': null},
      where:
          'kind IN (${List.filled(kinds.length, '?').join(', ')}) '
          "AND status != ? AND items_json != '[]'",
      whereArgs: [...kinds, QuizSessionStatus.inProgress.storageName],
    );
  }

  Future<QuizSession?> session(String id) async {
    final db = await _database();
    return _sessionIn(db, id);
  }

  Future<void> saveHelp(String sessionId, HelpUsage help, int nowMs) async {
    final db = await _database();
    await db.update(
      QuizSchema.sessions,
      {
        'pending_help_json': help.any ? jsonEncode(help.toJson()) : null,
        'updated_at': nowMs,
      },
      where: 'id = ? AND status = ?',
      whereArgs: [sessionId, QuizSessionStatus.inProgress.storageName],
    );
  }

  Future<RecordAnswerResult> recordAnswer(RecordAnswerCommand command) async {
    final db = await _database();
    return db.transaction((txn) async {
      final session = await _sessionIn(txn, command.sessionId);
      if (session == null) {
        throw StateError('Unknown quiz session ${command.sessionId}');
      }
      final entry = command.entry;
      final item = session.items[entry.itemIndex];
      final key = item.knowledgeKey;

      // 1. An attempt is counted once: a second call changes nothing.
      final existing = session.answers.where(
        (a) => a.itemIndex == entry.itemIndex && a.attempt == entry.attempt,
      );
      if (existing.isNotEmpty) {
        return RecordAnswerResult(
          outcome: existing.first.outcome,
          alreadyRecorded: true,
          session: session,
          card: await _cardIn(txn, key),
        );
      }
      if (session.current != entry) {
        throw StateError(
          'Turn $entry is not the current turn ${session.current} of '
          '${session.id}',
        );
      }

      final nowMs = command.answeredAt.millisecondsSinceEpoch;
      final help = session.pendingHelp;
      final chosen = command.chosenIndex;
      final outcome = AnswerOutcome.of(
        correct: chosen != null && item.choices[chosen].correct,
        help: help,
      );
      await txn.insert(QuizSchema.answers, {
        'session_id': session.id,
        'item_index': entry.itemIndex,
        'attempt': entry.attempt,
        'question_id': item.questionId,
        'knowledge_key': key.value,
        'game': session.params.isRevision ? 'revision' : item.game,
        'outcome': outcome.storageName,
        'help_json': jsonEncode(help.toJson()),
        'chosen_index': chosen ?? RecordedAnswer.noChoice,
        'duration_ms': command.durationMs,
        'answered_at': nowMs,
        'local_date': command.localDate.toIso(),
      });

      // The verses shown by a surah test question are discovered.
      for (final ref in (item.context['choice_refs'] ?? '').split(',')) {
        final verse = ref.split(':').map(int.tryParse).toList();
        if (verse.length != 2 || verse.contains(null)) continue;
        await txn.insert(QuizSchema.discoveredVerses, {
          'surah': verse[0],
          'ayah': verse[1],
          'first_seen_at': nowMs,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      // 2. The review card of the knowledge.
      var card = await _cardIn(txn, key);
      if (session.params.sendsToRevision) {
        final context = !session.params.isRevision
            ? AnswerContext.play
            : entry.attempt > 1
            ? AnswerContext.revisionRetry
            : AnswerContext.revision;
        final updated = ReviewScheduler(session.rules).apply(
          card: card,
          key: key,
          questionId: item.questionId,
          outcome: outcome,
          context: context,
          today: command.localDate,
        );
        if (updated != null) {
          await _saveCard(txn, updated, existed: card != null, nowMs: nowMs);
          card = updated;
        }
      }

      // 2b. What the player masters, and the medal it earns.
      if (session.kind.masteryStage case final stage?) {
        await QuizMasteryRows.answer(
          txn,
          session: session,
          item: item,
          stage: stage,
          right: outcome.isCorrect,
          today: command.localDate,
          nowMs: nowMs,
        );
      }

      // 3. The activity of the day (no UPSERT on Android 7's sqlite).
      final day = command.localDate.toIso();
      await txn.rawInsert(
        'INSERT OR IGNORE INTO ${QuizSchema.dailyActivity} (local_date) VALUES (?)',
        [day],
      );
      await txn.rawUpdate(
        'UPDATE ${QuizSchema.dailyActivity} SET quiz_answers = quiz_answers + 1 '
        'WHERE local_date = ?',
        [day],
      );

      // 4. The game: position, streak, retry.
      final queue = [...session.queue];
      if (outcome == AnswerOutcome.wrong &&
          session.params.retryAfterError &&
          entry.attempt == 1) {
        queue.insert(
          RoundRules.retryInsertIndex(
            position: session.position,
            queueLength: queue.length,
          ),
          QueueEntry(entry.itemIndex, 2),
        );
      }
      final position = session.position + 1;
      final lives = session.params.lives;
      if (lives != null && outcome == AnswerOutcome.wrong) {
        // The last life: the game ends here, in this transaction.
        final lost = session.answers.where((a) => !a.outcome.isCorrect).length;
        if (lost + 1 >= lives) queue.removeRange(position, queue.length);
      }
      final added = outcome.isCorrect ? command.ifRight : command.ifWrong;
      if (added != null) queue.add(QueueEntry(session.items.length));
      final values = <String, Object?>{
        if (added != null)
          'items_json': jsonEncode([
            for (final item in [...session.items, added])
              QuizSessionModel.itemToJson(item),
          ]),
        'queue_json': QuizSessionModel.queueToJson(queue),
        'position': position,
        'streak': RoundRules.nextStreak(session.streak, outcome),
        'pending_help_json': null,
        'updated_at': nowMs,
      };

      // 5. The last turn ends the game in the same transaction.
      if (position >= queue.length) {
        await _complete(
          txn,
          session: session,
          queue: queue,
          answers: [
            ...session.answers.map((a) => (a.itemIndex, a.attempt, a.outcome)),
            (entry.itemIndex, entry.attempt, outcome),
          ],
          values: values,
          nowMs: nowMs,
        );
      }
      await txn.update(
        QuizSchema.sessions,
        values,
        where: 'id = ?',
        whereArgs: [session.id],
      );

      return RecordAnswerResult(
        outcome: outcome,
        alreadyRecorded: false,
        session: (await _sessionIn(txn, session.id))!,
        card: card,
      );
    });
  }

  /// Takes the items [itemIndices] out of the game in progress [sessionId]
  /// (their questions were withdrawn): their turns leave the queue, played
  /// or not, so they count neither as a mistake nor in the result. A game
  /// left with nothing to play ends in the same transaction; with no item
  /// left at all, it ends without stars. Returns the updated game.
  Future<QuizSession?> removeItems(
    String sessionId,
    Set<int> itemIndices,
    int nowMs,
  ) async {
    final db = await _database();
    return db.transaction((txn) async {
      final session = await _sessionIn(txn, sessionId);
      if (session == null ||
          session.status != QuizSessionStatus.inProgress ||
          itemIndices.isEmpty) {
        return session;
      }
      final queue = <QueueEntry>[];
      var position = session.position;
      for (var i = 0; i < session.queue.length; i++) {
        final entry = session.queue[i];
        if (itemIndices.contains(entry.itemIndex)) {
          if (i < session.position) position--;
        } else {
          queue.add(entry);
        }
      }
      final values = <String, Object?>{
        'queue_json': QuizSessionModel.queueToJson(queue),
        'position': position,
        'updated_at': nowMs,
      };
      if (position >= queue.length) {
        await _complete(
          txn,
          session: session,
          queue: queue,
          answers: [
            for (final a in session.answers)
              (a.itemIndex, a.attempt, a.outcome),
          ],
          values: values,
          nowMs: nowMs,
        );
      }
      await txn.update(
        QuizSchema.sessions,
        values,
        where: 'id = ?',
        whereArgs: [session.id],
      );
      return _sessionIn(txn, session.id);
    });
  }

  Future<QuizSession?> appendItems(
    String sessionId,
    List<QuizItem> items,
    int nowMs,
  ) async {
    final db = await _database();
    return db.transaction((txn) async {
      final session = await _sessionIn(txn, sessionId);
      if (session == null ||
          session.status != QuizSessionStatus.inProgress ||
          items.isEmpty) {
        return session;
      }
      final first = session.items.length;
      await txn.update(
        QuizSchema.sessions,
        {
          'items_json': jsonEncode([
            for (final item in [...session.items, ...items])
              QuizSessionModel.itemToJson(item),
          ]),
          'queue_json': QuizSessionModel.queueToJson([
            ...session.queue,
            for (var i = 0; i < items.length; i++) QueueEntry(first + i),
          ]),
          'updated_at': nowMs,
        },
        where: 'id = ?',
        whereArgs: [sessionId],
      );
      return _sessionIn(txn, sessionId);
    });
  }

  Future<QuizSession?> finishEarly(String sessionId, int nowMs) async {
    final db = await _database();
    return db.transaction((txn) async {
      final session = await _sessionIn(txn, sessionId);
      if (session == null || session.status != QuizSessionStatus.inProgress) {
        return session;
      }
      final queue = session.queue.take(session.position).toList();
      final values = <String, Object?>{
        'queue_json': QuizSessionModel.queueToJson(queue),
        'updated_at': nowMs,
      };
      if (queue.isEmpty) {
        values['status'] = QuizSessionStatus.abandoned.storageName;
      } else {
        await _complete(
          txn,
          session: session,
          queue: queue,
          answers: [
            for (final a in session.answers)
              (a.itemIndex, a.attempt, a.outcome),
          ],
          values: values,
          nowMs: nowMs,
        );
      }
      await txn.update(
        QuizSchema.sessions,
        values,
        where: 'id = ?',
        whereArgs: [sessionId],
      );
      return _sessionIn(txn, sessionId);
    });
  }

  Future<int> bestScore(QuizSessionKind kind, String ref) async {
    final db = await _database();
    final rows = await db.query(
      QuizSchema.sessions,
      columns: ['result_json'],
      where: 'kind = ? AND ref = ? AND status = ? AND result_json IS NOT NULL',
      whereArgs: [
        kind.storageName,
        ref,
        QuizSessionStatus.completed.storageName,
      ],
    );
    var best = 0;
    for (final row in rows) {
      final result = QuizSessionResult.fromJson(
        jsonDecode(row['result_json']! as String) as Map<String, dynamic>,
      );
      best = math.max(best, result.alone + result.withHelp);
    }
    return best;
  }

  /// Deletes the review cards of [keys] (no presentation left to show).
  Future<void> deleteCards(Iterable<KnowledgeKey> keys) async {
    final values = [for (final key in keys) key.value];
    if (values.isEmpty) return;
    final db = await _database();
    await db.delete(
      QuizSchema.reviewCards,
      where: 'knowledge_key IN (${List.filled(values.length, '?').join(', ')})',
      whereArgs: values,
    );
  }

  /// Ends [session] in the current transaction: fills [values] with the
  /// status and result, and saves the round result. The result counts the
  /// first attempts of the items still in [queue]; a round with no item
  /// left gets no stars and no round result.
  Future<void> _complete(
    DatabaseExecutor txn, {
    required QuizSession session,
    required List<QueueEntry> queue,
    required List<(int, int, AnswerOutcome)> answers,
    required Map<String, Object?> values,
    required int nowMs,
  }) async {
    final active = {for (final entry in queue) entry.itemIndex};
    final firsts = [
      for (final (itemIndex, attempt, outcome) in answers)
        if (attempt == 1 && active.contains(itemIndex)) outcome,
    ];
    final isManche = session.kind == QuizSessionKind.manche;
    final stars = isManche && firsts.isNotEmpty
        ? RoundRules.stars(firsts)
        : null;
    values['status'] = QuizSessionStatus.completed.storageName;
    values['completed_at'] = nowMs;
    values['result_json'] = jsonEncode(
      QuizSessionResult(
        stars: stars,
        alone: firsts.where((o) => o == AnswerOutcome.alone).length,
        withHelp: firsts.where((o) => o == AnswerOutcome.withHelp).length,
        wrong: firsts.where((o) => o == AnswerOutcome.wrong).length,
      ).toJson(),
    );
    if (isManche && stars != null) {
      await _saveMancheResult(
        txn,
        mancheId: session.ref,
        recitId: session.items.first.context['recit_id'] ?? '',
        stars: stars,
        nowMs: nowMs,
      );
    }
    if (session.kind == QuizSessionKind.surahTest && firsts.isNotEmpty) {
      await _saveSurahTest(
        txn,
        session: session,
        score: firsts.where((outcome) => outcome.isCorrect).length,
        questions: firsts.length,
        nowMs: nowMs,
      );
    }
  }

  /// The result of a surah test, and its medal once every part frozen with
  /// the game is passed. A part passed once stays passed, a medal earned
  /// stays earned.
  Future<void> _saveSurahTest(
    DatabaseExecutor txn, {
    required QuizSession session,
    required int score,
    required int questions,
    required int nowMs,
  }) async {
    final part = SurahTestPart.parse(session.ref);
    const where = 'surah = ? AND start_ayah = ? AND end_ayah = ?';
    List<Object?> key(SurahTestPart part) => [part.surah, part.start, part.end];
    await txn.insert(QuizSchema.surahTests, {
      'surah': part.surah,
      'start_ayah': part.start,
      'end_ayah': part.end,
      'updated_at': nowMs,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    final before = (await txn.query(
      QuizSchema.surahTests,
      where: where,
      whereArgs: key(part),
    )).single;
    final threshold = (session.context['threshold'] as num?)?.toDouble() ?? 0.8;
    final passed = score >= SurahTestRules.passScore(threshold, questions);
    final firstPassedAt =
        before['first_passed_at'] as int? ?? (passed ? nowMs : null);
    await txn.update(
      QuizSchema.surahTests,
      {
        'attempts': (before['attempts']! as int) + 1,
        'last_score': score,
        'best_score': math.max(before['best_score']! as int, score),
        'question_count': questions,
        'first_passed_at': firstPassedAt,
        'review_pending': firstPassedAt == null ? 1 : 0,
        'updated_at': nowMs,
      },
      where: where,
      whereArgs: key(part),
    );
    if (firstPassedAt == null) return;
    final parts = [
      for (final ref in session.context['parts'] as List? ?? [session.ref])
        SurahTestPart.parse('$ref'),
    ];
    for (final other in parts) {
      final rows = await txn.query(
        QuizSchema.surahTests,
        where: '$where AND first_passed_at IS NOT NULL',
        whereArgs: key(other),
      );
      if (rows.isEmpty) return;
    }
    await txn.insert(QuizSchema.surahMedals, {
      'surah': part.surah,
      'earned_at': nowMs,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<QuizSession?> latestSession(QuizSessionKind kind, String ref) async {
    final db = await _database();
    final rows = await db.query(
      QuizSchema.sessions,
      where: 'kind = ? AND ref = ?',
      whereArgs: [kind.storageName, ref],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : _load(db, rows.single);
  }

  Future<DailyPick?> dailyPick(LocalDate date) async {
    final db = await _database();
    final rows = await db.query(
      QuizSchema.dailyPicks,
      where: 'local_date = ?',
      whereArgs: [date.toIso()],
    );
    return rows.isEmpty ? null : _pickFromRow(rows.single);
  }

  Future<DailyPick> saveDailyPick(DailyPick pick, int nowMs) async {
    final db = await _database();
    // Two callers at once keep the same pick.
    await db.rawInsert(
      'INSERT OR IGNORE INTO ${QuizSchema.dailyPicks} '
      '(local_date, question_id, knowledge_key, created_at) VALUES (?, ?, ?, ?)',
      [pick.date.toIso(), pick.questionId, pick.knowledgeKey.value, nowMs],
    );
    return (await dailyPick(pick.date))!;
  }

  Future<void> deleteDailyPick(LocalDate date) async {
    final db = await _database();
    await db.delete(
      QuizSchema.dailyPicks,
      where: 'local_date = ?',
      whereArgs: [date.toIso()],
    );
  }

  Future<List<DailyPick>> dailyPicksFrom(LocalDate from) async {
    final db = await _database();
    final rows = await db.query(
      QuizSchema.dailyPicks,
      where: 'local_date >= ?',
      whereArgs: [from.toIso()],
      orderBy: 'local_date ASC',
    );
    return rows.map(_pickFromRow).toList();
  }

  Future<Set<String>> dailyQuestionIdsAnswered() async {
    final db = await _database();
    final rows = await db.rawQuery(
      'SELECT DISTINCT a.question_id AS id FROM ${QuizSchema.answers} a '
      'JOIN ${QuizSchema.sessions} s ON s.id = a.session_id '
      'WHERE s.kind = ?',
      [QuizSessionKind.dailyQuestion.storageName],
    );
    return {for (final row in rows) row['id']! as String};
  }

  Future<Map<String, int>> lastAnswerByKnowledge() async {
    final db = await _database();
    final rows = await db.rawQuery(
      'SELECT knowledge_key, MAX(answered_at) AS last '
      'FROM ${QuizSchema.answers} GROUP BY knowledge_key',
    );
    return {
      for (final row in rows)
        row['knowledge_key']! as String: row['last']! as int,
    };
  }

  static DailyPick _pickFromRow(Map<String, Object?> row) => DailyPick(
    date: LocalDate.parse(row['local_date']! as String),
    questionId: row['question_id']! as String,
    knowledgeKey: KnowledgeKey.parse(row['knowledge_key']! as String),
  );

  Future<Set<String>> correctKnowledgeKeys(String prefix) async {
    final db = await _database();
    final rows = await db.rawQuery(
      'SELECT DISTINCT knowledge_key FROM ${QuizSchema.answers} '
      'WHERE outcome != ? AND knowledge_key LIKE ?',
      [AnswerOutcome.wrong.storageName, '$prefix%'],
    );
    return {for (final row in rows) row['knowledge_key']! as String};
  }

  Future<Map<String, bool>> lastAnswers(String prefix) async {
    final db = await _database();
    final rows = await db.query(
      QuizSchema.answers,
      columns: ['knowledge_key', 'outcome'],
      where: 'attempt = 1 AND knowledge_key LIKE ?',
      whereArgs: ['$prefix%'],
      orderBy: 'id ASC',
    );
    final last = <String, bool>{};
    for (final row in rows) {
      final key = row['knowledge_key']! as String;
      // Moves the key to the end: the map keeps the order of the answers.
      last
        ..remove(key)
        ..[key] = row['outcome'] != AnswerOutcome.wrong.storageName;
    }
    return last;
  }

  Future<void> abandon(String sessionId, int nowMs) async {
    final db = await _database();
    await db.update(
      QuizSchema.sessions,
      {'status': QuizSessionStatus.abandoned.storageName, 'updated_at': nowMs},
      where: 'id = ? AND status = ?',
      whereArgs: [sessionId, QuizSessionStatus.inProgress.storageName],
    );
  }

  Future<Set<String>> answeredKnowledgeKeys() async {
    final db = await _database();
    final rows = await db.rawQuery(
      'SELECT DISTINCT knowledge_key FROM ${QuizSchema.answers}',
    );
    return {for (final row in rows) row['knowledge_key']! as String};
  }

  Future<String?> lastPlayedRef(QuizSessionKind kind) async {
    final db = await _database();
    final rows = await db.query(
      QuizSchema.sessions,
      columns: ['ref'],
      where: 'kind = ?',
      whereArgs: [kind.storageName],
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single['ref'] as String?;
  }

  Future<Map<String, MancheResult>> mancheResults() async {
    final db = await _database();
    return {
      for (final row in await db.query(QuizSchema.mancheResults))
        row['manche_id']! as String: MancheResult(
          mancheId: row['manche_id']! as String,
          recitId: row['recit_id']! as String,
          bestStars: row['best_stars']! as int,
          lastStars: row['last_stars']! as int,
          completedCount: row['completed_count']! as int,
          firstCompletedAt: row['first_completed_at'] == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(
                  row['first_completed_at']! as int,
                  isUtc: true,
                ),
        ),
    };
  }

  Future<List<ReviewCard>> dueCards(LocalDate today, {int? limit}) async {
    final db = await _database();
    final rows = await db.query(
      QuizSchema.reviewCards,
      where: 'mastered = 0 AND due_date <= ?',
      whereArgs: [today.toIso()],
      orderBy: 'due_date ASC, created_at ASC',
      limit: limit,
    );
    return rows.map(QuizSessionModel.cardFromRow).toList();
  }

  Future<ReviewCard?> card(KnowledgeKey key) async =>
      _cardIn(await _database(), key);

  Future<LocalDate?> nextDueDate() async {
    final db = await _database();
    final rows = await db.rawQuery(
      'SELECT MIN(due_date) AS due FROM ${QuizSchema.reviewCards} WHERE mastered = 0',
    );
    return LocalDate.tryParse(rows.single['due'] as String?);
  }

  Future<int> answersOn(LocalDate date) async {
    final db = await _database();
    final rows = await db.query(
      QuizSchema.dailyActivity,
      columns: ['quiz_answers'],
      where: 'local_date = ?',
      whereArgs: [date.toIso()],
    );
    return rows.isEmpty ? 0 : rows.single['quiz_answers']! as int;
  }

  /// Erases the quiz progress (« Recommencer à zéro »). The days of
  /// practice stay (gap 9 of the design file): `daily_activity` is kept.
  Future<void> clear() async {
    final db = await _database();
    await db.transaction((txn) async {
      await txn.delete(QuizSchema.sessions);
      await txn.delete(QuizSchema.answers);
      await txn.delete(QuizSchema.reviewCards);
      await txn.delete(QuizSchema.mancheResults);
      await txn.delete(QuizSchema.dailyPicks);
      await txn.delete(QuizSchema.listeningPassages);
      await txn.delete(QuizSchema.devineStats);
      await txn.delete(QuizSchema.devineConfusions);
      await txn.delete(QuizSchema.surahTests);
      await txn.delete(QuizSchema.surahMedals);
      await txn.delete(QuizSchema.discoveredVerses);
      await txn.delete(QuizSchema.duels);
      await txn.delete(QuizSchema.mastery);
      // These two come from the days of practice, which are kept.
      await txn.delete(
        QuizSchema.badges,
        where: 'badge NOT IN (?, ?)',
        whereArgs: ['une_semaine', 'un_mois'],
      );
    });
  }

  Future<QuizSession?> _sessionIn(DatabaseExecutor db, String id) async {
    final rows = await db.query(
      QuizSchema.sessions,
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : _load(db, rows.single);
  }

  Future<QuizSession> _load(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    final answers = await db.query(
      QuizSchema.answers,
      where: 'session_id = ?',
      whereArgs: [row['id']],
      orderBy: 'id ASC',
    );
    return QuizSessionModel.fromRow(
      row,
      answers.map(QuizSessionModel.answerFromRow).toList(),
    );
  }

  Future<ReviewCard?> _cardIn(DatabaseExecutor db, KnowledgeKey key) async {
    final rows = await db.query(
      QuizSchema.reviewCards,
      where: 'knowledge_key = ?',
      whereArgs: [key.value],
    );
    return rows.isEmpty ? null : QuizSessionModel.cardFromRow(rows.single);
  }

  Future<void> _saveCard(
    DatabaseExecutor db,
    ReviewCard card, {
    required bool existed,
    required int nowMs,
  }) async {
    final row = QuizSessionModel.cardToRow(card, nowMs);
    if (existed) {
      await db.update(
        QuizSchema.reviewCards,
        row,
        where: 'knowledge_key = ?',
        whereArgs: [card.key.value],
      );
    } else {
      await db.insert(QuizSchema.reviewCards, {...row, 'created_at': nowMs});
    }
  }

  Future<void> _saveMancheResult(
    DatabaseExecutor db, {
    required String mancheId,
    required String recitId,
    required int stars,
    required int nowMs,
  }) async {
    final rows = await db.query(
      QuizSchema.mancheResults,
      where: 'manche_id = ?',
      whereArgs: [mancheId],
    );
    if (rows.isEmpty) {
      await db.insert(QuizSchema.mancheResults, {
        'manche_id': mancheId,
        'recit_id': recitId,
        'best_stars': stars,
        'last_stars': stars,
        'completed_count': 1,
        'first_completed_at': nowMs,
        'last_completed_at': nowMs,
      });
      return;
    }
    final previous = rows.single;
    await db.update(
      QuizSchema.mancheResults,
      {
        'best_stars': RoundRules.bestStars(
          previous['best_stars'] as int?,
          stars,
        ),
        'last_stars': stars,
        'completed_count': (previous['completed_count']! as int) + 1,
        'last_completed_at': nowMs,
      },
      where: 'manche_id = ?',
      whereArgs: [mancheId],
    );
  }
}
