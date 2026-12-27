import 'package:sqflite/sqflite.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../../domain/entities/quiz/mastery.dart' show MasteryWay;
import '../../../domain/entities/quiz/progress/knowledge_key.dart';
import '../../../domain/repositories/quiz/mastery_repository.dart';
import '../../datasources/quiz/quiz_mastery_rows.dart';
import '../../datasources/quiz/quiz_schema.dart';

class MasteryRepositoryImpl implements MasteryRepository {
  final Future<Database> Function() _database;
  final QuizClock _clock;

  MasteryRepositoryImpl(this._database, this._clock);

  static DateTime _time(Object? ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms! as int, isUtc: true);

  /// The records of a kind of key (`verset`), of [surah] or of all.
  Future<List<MasteryRecord>> _records(String kind, {int? surah}) async {
    final rows = await (await _database()).query(
      QuizSchema.mastery,
      where: 'key LIKE ?${surah == null ? '' : ' AND surah = ?'}',
      whereArgs: ['$kind:%', ?surah],
    );
    return [
      for (final row in rows)
        MasteryRecord(
          key: KnowledgeKey.parse(row['key']! as String),
          discoveredAt: row['discovered_at'] == null
              ? null
              : _time(row['discovered_at']),
          state: QuizMasteryRows.stateOf(row),
          updatedAt: _time(row['updated_at']),
        ),
    ];
  }

  static int _ayahOf(MasteryRecord record) =>
      int.parse(record.key.value.split(':')[2]);

  @override
  Future<Map<int, MasteryRecord>> verses(
    int surah, [
    MasteryWay way = MasteryWay.reading,
  ]) async => {
    for (final record in await _records(way.kind, surah: surah))
      _ayahOf(record): record,
  };

  @override
  Future<Map<int, Map<int, MasteryRecord>>> allVerses([
    MasteryWay way = MasteryWay.reading,
  ]) async {
    final all = <int, Map<int, MasteryRecord>>{};
    for (final record in await _records(way.kind)) {
      (all[QuizMasteryRows.surahOf(record.key)] ??= {})[_ayahOf(record)] =
          record;
    }
    return all;
  }

  @override
  Future<MasteryWay?> lastWay() async {
    final rows = await (await _database()).query(
      QuizSchema.mastery,
      columns: ['key'],
      where: [for (final _ in MasteryWay.values) 'key LIKE ?'].join(' OR '),
      whereArgs: [for (final way in MasteryWay.values) '${way.kind}:%'],
      orderBy: 'updated_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : MasteryWay.of(rows.single['key']! as String);
  }

  @override
  Future<Map<int, MasteryRecord>> numbers() async => {
    for (final record in await _records('numero'))
      QuizMasteryRows.surahOf(record.key): record,
  };

  @override
  Future<void> discover(Iterable<KnowledgeKey> keys) async {
    final nowMs = _clock.nowUtc().millisecondsSinceEpoch;
    await (await _database()).transaction((txn) async {
      for (final key in keys) {
        await QuizMasteryRows.ensure(txn, key, nowMs);
        await txn.update(
          QuizSchema.mastery,
          {'discovered_at': nowMs, 'updated_at': nowMs},
          where: 'key = ? AND discovered_at IS NULL',
          whereArgs: [key.value],
        );
      }
    });
  }

  @override
  Future<Map<int, DateTime>> medals() async => {
    for (final row in await (await _database()).query(
      QuizSchema.surahMedals,
      orderBy: 'earned_at',
    ))
      row['surah']! as int: _time(row['earned_at']),
  };
}
