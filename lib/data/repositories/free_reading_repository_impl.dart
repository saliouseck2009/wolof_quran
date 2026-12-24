import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/reading/local_date.dart';
import '../../domain/entities/free_reading_day.dart';
import '../../domain/repositories/free_reading_repository.dart';
import '../datasources/database_helper.dart';

/// One row a day in the table of the reading sessions, under
/// [DatabaseHelper.freeReadingGoalId] instead of a goal.
class FreeReadingRepositoryImpl implements FreeReadingRepository {
  static const _table = DatabaseHelper.readingSessionsTable;
  static const _idPrefix = 'free-';

  final Future<Database> Function() _open;
  final DateTime Function() _now;

  FreeReadingRepositoryImpl(this._open, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  @override
  Future<List<FreeReadingDay>> days() async {
    final rows = await (await _open()).query(
      _table,
      where: 'goal_id = ?',
      whereArgs: [DatabaseHelper.freeReadingGoalId],
      orderBy: 'id',
    );
    return [for (final row in rows) ?_dayFromRow(row)];
  }

  @override
  Future<FreeReadingDay?> day(LocalDate day) async => _read(await _open(), day);

  @override
  Future<FreeReadingDay?> add(
    LocalDate day, {
    int? page,
    Duration active = Duration.zero,
  }) async {
    final db = await _open();
    return db.transaction((txn) async {
      final stored = await _read(txn, day);
      final added = page != null && !(stored?.pages.contains(page) ?? false);
      if (stored == null && page == null) return null;
      if (!added && active == Duration.zero) return stored;
      final updated = FreeReadingDay(
        day: day,
        pages: {...?stored?.pages, ?page},
        active: (stored?.active ?? Duration.zero) + active,
      );
      await _write(txn, updated, isNew: stored == null);
      return updated;
    });
  }

  @override
  Future<FreeReadingDay?> removePage(LocalDate day, int page) async {
    final db = await _open();
    return db.transaction((txn) async {
      final stored = await _read(txn, day);
      if (stored == null || !stored.pages.contains(page)) return stored;
      final pages = {...stored.pages}..remove(page);
      if (pages.isEmpty) {
        await txn.delete(_table, where: 'id = ?', whereArgs: [_id(day)]);
        return null;
      }
      final updated = FreeReadingDay(
        day: day,
        pages: pages,
        active: stored.active,
      );
      await _write(txn, updated, isNew: false);
      return updated;
    });
  }

  static String _id(LocalDate day) => '$_idPrefix${day.toIso()}';

  Future<FreeReadingDay?> _read(DatabaseExecutor db, LocalDate day) async {
    final rows = await db.query(
      _table,
      where: 'id = ?',
      whereArgs: [_id(day)],
      limit: 1,
    );
    return rows.isEmpty ? null : _dayFromRow(rows.first);
  }

  Future<void> _write(
    DatabaseExecutor db,
    FreeReadingDay day, {
    required bool isNew,
  }) async {
    final now = _now().millisecondsSinceEpoch;
    final values = {
      'ended_at': now,
      'active_ms': day.active.inMilliseconds,
      'pages_viewed_json': jsonEncode(day.pages.toList()..sort()),
    };
    if (isNew) {
      await db.insert(_table, {
        'id': _id(day.day),
        'goal_id': DatabaseHelper.freeReadingGoalId,
        'started_at': now,
        ...values,
      });
    } else {
      await db.update(
        _table,
        values,
        where: 'id = ?',
        whereArgs: [_id(day.day)],
      );
    }
  }

  /// The day is in the id, so a trip to another time zone does not move it.
  static FreeReadingDay? _dayFromRow(Map<String, Object?> row) {
    final id = row['id'] as String;
    final day = LocalDate.tryParse(
      id.startsWith(_idPrefix) ? id.substring(_idPrefix.length) : null,
    );
    if (day == null) return null;
    final pages = jsonDecode(row['pages_viewed_json'] as String? ?? '[]');
    return FreeReadingDay(
      day: day,
      pages: pages is List ? pages.whereType<int>().toSet() : const {},
      active: Duration(milliseconds: row['active_ms'] as int? ?? 0),
    );
  }
}
