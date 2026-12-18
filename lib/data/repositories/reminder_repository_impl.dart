import 'dart:math';
import 'package:sqflite/sqflite.dart';
import '../../domain/entities/reminders/reminder_card.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../datasources/database_helper.dart';
import '../datasources/quiz/quiz_content_store.dart';

class ReminderRepositoryImpl implements ReminderRepository {
  final DatabaseHelper databaseHelper;
  final QuizContentStore contentStore;
  final Random random;
  final Future<String?> Function() installedVersion;
  final Future<Database> Function() databaseProvider;

  ReminderRepositoryImpl({
    required this.databaseHelper,
    required this.contentStore,
    required this.installedVersion,
    Future<Database> Function()? databaseProvider,
    Random? random,
  }) : databaseProvider = databaseProvider ?? (() => databaseHelper.database),
       random = random ?? Random();

  @override
  Future<ReminderCard?> dailyReminder({
    required String localDate,
    required String locale,
  }) async {
    final version = await installedVersion();
    if (version == null) return null;
    final pack = await contentStore.readPack(version, 'rappels');
    final rows = (pack['cards'] ?? pack['rappels'] ?? const <dynamic>[])
        .whereType<Map>()
        .toList();
    if (rows.isEmpty) return null;
    final db = await databaseProvider();
    final existing = await db.query(
      'reminder_cards',
      where: 'daily_date = ?',
      whereArgs: [localDate],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final id = existing.first['id'] as String;
      final row = rows.firstWhere(
        (r) => '${r['id']}' == id,
        orElse: () => <String, dynamic>{},
      );
      return row.isEmpty ? null : _parse(row, locale);
    }
    final history = await db.query(
      'reminder_cards',
      columns: ['id', 'viewed_at'],
      where: 'viewed_at IS NOT NULL',
      orderBy: 'viewed_at DESC',
    );
    final viewedAt = <String, int>{
      for (final row in history)
        if (row['id'] is String && row['viewed_at'] is int)
          row['id'] as String: row['viewed_at'] as int,
    };
    final recentIds = viewedAt.keys.take(3).toSet();
    final recentThemes = rows
        .where((r) => recentIds.contains('${r['id']}'))
        .map<String>((r) => '${r['theme'] ?? ''}')
        .where((String theme) => theme.isNotEmpty)
        .toSet();
    final eligible = rows.where((r) => r['type'] != 'mise_en_garde').toList();
    final unseen = eligible
        .where((r) => !viewedAt.containsKey('${r['id']}'))
        .where((r) => !recentThemes.contains('${r['theme'] ?? ''}'))
        .toList();
    final oldest = eligible
      ..sort(
        (a, b) => (viewedAt['${a['id']}'] ?? 0).compareTo(
          viewedAt['${b['id']}'] ?? 0,
        ),
      );
    final selected = (unseen.isNotEmpty ? unseen : oldest.take(1).toList())
      ..shuffle(random);
    if (selected.isEmpty) return null;
    final card = _parse(selected.first, locale);
    await db.insert('reminder_cards', {
      'id': card.id,
      'kind': 'rappel',
      'daily_date': localDate,
      'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    return card;
  }

  @override
  Future<List<ReminderCard>> feed({
    required String localDate,
    required String locale,
    required ReminderKind kind,
  }) async {
    final version = await installedVersion();
    if (version == null) return const [];
    final packId = kind == ReminderKind.invocation ? 'invocations' : 'rappels';
    final pack = await contentStore.readPack(version, packId);
    final rows = (pack[packId] as List? ?? const []).whereType<Map>().toList();
    final cards = rows
        .where(
          (row) =>
              kind == ReminderKind.invocation || row['type'] != 'mise_en_garde',
        )
        .map((row) => _parse(row, locale, kind))
        .toList();
    final daily = kind == ReminderKind.reminder
        ? await dailyReminder(localDate: localDate, locale: locale)
        : null;
    final db = await databaseProvider();
    final history = await db.query(
      'reminder_cards',
      columns: ['id', 'viewed_at'],
    );
    final viewedAt = <String, int>{
      for (final row in history)
        if (row['id'] is String && row['viewed_at'] is int)
          row['id'] as String: row['viewed_at'] as int,
    };
    cards.sort((a, b) {
      if (a.id == daily?.id) return -1;
      if (b.id == daily?.id) return 1;
      final aViewed = viewedAt[a.id];
      final bViewed = viewedAt[b.id];
      if (aViewed == null && bViewed != null) return -1;
      if (aViewed != null && bViewed == null) return 1;
      if (aViewed != null && bViewed != null) return aViewed.compareTo(bViewed);
      return a.theme.compareTo(b.theme);
    });
    return cards;
  }

  @override
  Future<List<ReminderCard>> favorites({required String locale}) async {
    final version = await installedVersion();
    if (version == null) return const [];
    final db = await databaseProvider();
    final rows = await db.query(
      'reminder_cards',
      where: 'kept_at IS NOT NULL',
      orderBy: 'kept_at DESC',
    );
    final result = <ReminderCard>[];
    for (final row in rows) {
      final kind = row['kind'] == 'invocation'
          ? ReminderKind.invocation
          : ReminderKind.reminder;
      final packId = kind == ReminderKind.invocation
          ? 'invocations'
          : 'rappels';
      final pack = await contentStore.readPack(version, packId);
      final values = (pack[packId] as List? ?? const []).whereType<Map>();
      for (final value in values) {
        if ('${value['id']}' == row['id']) {
          result.add(_parse(value, locale, kind));
        }
      }
    }
    return result;
  }

  ReminderCard _parse(
    Map row,
    String locale, [
    ReminderKind kind = ReminderKind.reminder,
  ]) {
    String text(String key, String fallback) =>
        '${row[key] ?? row['${key}_$locale'] ?? row['${key}_fr'] ?? fallback}';
    return ReminderCard(
      id: '${row['id']}',
      kind: kind,
      surah: row['sourate'] as int,
      startAyah: row['verset_debut'] as int,
      endAyah: (row['verset_fin'] as int?) ?? (row['verset_debut'] as int),
      theme: text('theme', ''),
      title: text('titre', ''),
      arabic: kind == ReminderKind.invocation
          ? text('ar_invocation', text('ar_verset', ''))
          : text('ar', ''),
      translation: locale == 'ar'
          ? ''
          : kind == ReminderKind.invocation
          ? text('fr_invocation', '')
          : text(locale == 'en' ? 'en' : 'fr', ''),
      context: row['contexte']?.toString(),
    );
  }

  @override
  Future<void> markViewed(String id, DateTime at) async =>
      (await databaseProvider()).update(
        'reminder_cards',
        {
          'viewed_at': at.toUtc().millisecondsSinceEpoch,
          'updated_at': at.toUtc().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

  @override
  Future<void> setKept(String id, DateTime? at) async =>
      (await databaseProvider()).update(
        'reminder_cards',
        {
          'kept_at': at?.toUtc().millisecondsSinceEpoch,
          'updated_at': DateTime.now().toUtc().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
}
