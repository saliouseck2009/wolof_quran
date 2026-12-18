import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/quiz/listening_passage.dart';
import '../../../domain/repositories/quiz/listening_passage_repository.dart';
import 'quiz_schema.dart';

/// « Après l'écoute » passages in the v7 table `quiz_listening_passages`.
class QuizListeningLocalDataSource implements ListeningPassageRepository {
  QuizListeningLocalDataSource(Database database)
    : _open = (() async => database);

  /// Opens the database on first use (the tafsir starts before it).
  QuizListeningLocalDataSource.lazy(this._open);

  final Future<Database> Function() _open;

  static const _pending = 'pending';

  @override
  Future<ListeningPassage?> latestPending() async {
    final database = await _open();
    final rows = await database.query(
      QuizSchema.listeningPassages,
      where: 'status = ?',
      whereArgs: [_pending],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.single);
  }

  @override
  Future<ListeningPassage?> passage(String id) async {
    final database = await _open();
    final rows = await database.query(
      QuizSchema.listeningPassages,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.single);
  }

  @override
  Future<void> save(ListeningPassage passage) async {
    final database = await _open();
    await database.insert(
      QuizSchema.listeningPassages,
      _toRow(passage),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deletePendingExcept(String keepId) async {
    final database = await _open();
    await database.delete(
      QuizSchema.listeningPassages,
      where: 'status = ? AND id != ?',
      whereArgs: [_pending, keepId],
    );
  }

  @override
  Future<DateTime?> lastCreatedAt() async {
    final database = await _open();
    final rows = await database.rawQuery(
      'SELECT MAX(created_at) AS last FROM ${QuizSchema.listeningPassages}',
    );
    final last = rows.single['last'] as int?;
    return last == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(last, isUtc: true);
  }

  @override
  Future<Set<String>> versesAskedSince(DateTime since) async {
    final database = await _open();
    final rows = await database.rawQuery(
      '''
      SELECT DISTINCT knowledge_key FROM ${QuizSchema.answers}
      WHERE knowledge_key LIKE 'epreuve:%' AND answered_at >= ?
    ''',
      [since.millisecondsSinceEpoch],
    );
    return {
      for (final row in rows)
        if ((row['knowledge_key'] as String).split(':') case [
          _,
          final s,
          final v,
          _,
        ])
          '$s:$v',
    };
  }

  static Map<String, Object?> _toRow(ListeningPassage passage) => {
    'id': passage.id,
    'surah': passage.surah,
    'start_ayah': passage.startAyah,
    'end_ayah': passage.endAyah,
    'next_ayah': passage.nextAyah,
    'status': passage.status.storageName,
    'question_ids_json': jsonEncode(passage.questionIds),
    'content_version': passage.contentVersion,
    'created_at': passage.createdAt.millisecondsSinceEpoch,
    'updated_at': passage.updatedAt.millisecondsSinceEpoch,
    'completed_at': passage.completedAt?.millisecondsSinceEpoch,
  };

  static ListeningPassage _fromRow(Map<String, Object?> row) {
    DateTime time(Object? ms) =>
        DateTime.fromMillisecondsSinceEpoch(ms! as int, isUtc: true);
    return ListeningPassage(
      id: row['id']! as String,
      surah: row['surah']! as int,
      startAyah: row['start_ayah']! as int,
      endAyah: row['end_ayah']! as int,
      nextAyah: row['next_ayah'] as int?,
      status: ListeningPassageStatus.fromStorage(row['status']! as String),
      questionIds: (jsonDecode(row['question_ids_json']! as String) as List)
          .cast<String>(),
      contentVersion: row['content_version']! as String,
      createdAt: time(row['created_at']),
      updatedAt: time(row['updated_at']),
      completedAt: row['completed_at'] == null
          ? null
          : time(row['completed_at']),
    );
  }
}
