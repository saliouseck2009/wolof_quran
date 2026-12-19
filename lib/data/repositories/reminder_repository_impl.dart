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
      'reminder_daily',
      where: 'local_date = ?',
      whereArgs: [localDate],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final id = existing.first['card_id'] as String;
      final row = rows.firstWhere(
        (r) => '${r['id']}' == id,
        orElse: () => <String, dynamic>{},
      );
      return row.isEmpty ? null : _parse(row, locale);
    }
    final history = await db.query(
      'reminder_cards',
      columns: ['id', 'viewed_at'],
    );
    final viewedAt = <String, int>{
      for (final row in history)
        if (row['id'] is String && row['viewed_at'] is int)
          row['id'] as String: row['viewed_at'] as int,
    };
    final dailyHistory = await db.query(
      'reminder_daily',
      orderBy: 'local_date DESC',
      limit: 3,
    );
    final recentThemes = dailyHistory.map((r) => '${r['theme']}').toSet();
    final dailyIds = (await db.query(
      'reminder_daily',
      columns: ['card_id'],
    )).map((r) => '${r['card_id']}').toSet();
    final eligible = rows.where((r) => r['type'] != 'mise_en_garde').toList();
    final unseen = eligible
        .where(
          (r) =>
              !viewedAt.containsKey('${r['id']}') &&
              !dailyIds.contains('${r['id']}'),
        )
        .where((r) => !recentThemes.contains('${r['theme'] ?? ''}'))
        .toList();
    final lastDaily = <String, int>{
      for (final row in dailyHistory)
        if (row['card_id'] is String && row['created_at'] is int)
          row['card_id'] as String: row['created_at'] as int,
    };
    final oldest = eligible
      ..sort(
        (a, b) => (viewedAt['${a['id']}'] ?? 0).compareTo(
          viewedAt['${b['id']}'] ?? 0,
        ),
      );
    if (unseen.isEmpty) {
      oldest.sort((a, b) {
        final result = (lastDaily['${a['id']}'] ?? 0).compareTo(
          lastDaily['${b['id']}'] ?? 0,
        );
        return result == 0 ? '${a['id']}'.compareTo('${b['id']}') : result;
      });
    }
    final selected = (unseen.isNotEmpty ? unseen : oldest.take(1).toList())
      ..shuffle(random);
    if (selected.isEmpty) return null;
    final card = _parse(selected.first, locale);
    await db.insert('reminder_daily', {
      'local_date': localDate,
      'card_id': card.id,
      'theme': card.theme,
      'kind': 'rappel',
      'created_at': DateTime.parse(localDate).millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await db.insert('reminder_cards', {
      'id': card.id,
      'kind': 'rappel',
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
    final cards = rows.map((row) => _parse(row, locale, kind)).toList();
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
    if (kind == ReminderKind.reminder) {
      final unseen = cards
          .where((c) => !viewedAt.containsKey(c.id) && c.id != daily?.id)
          .toList();
      final rest = cards
          .where((c) => viewedAt.containsKey(c.id) && c.id != daily?.id)
          .toList();
      final byTheme = <String, List<ReminderCard>>{};
      for (final card in unseen) {
        (byTheme[card.theme] ??= []).add(card);
      }
      final themes = byTheme.keys.toList()..shuffle(random);
      final alternating = <ReminderCard>[];
      while (themes.isNotEmpty) {
        for (final theme in List<String>.from(themes)) {
          final bucket = byTheme[theme]!;
          alternating.add(bucket.removeAt(0));
          if (bucket.isEmpty) themes.remove(theme);
        }
      }
      cards
        ..clear()
        ..addAll([if (daily != null) daily, ...alternating, ...rest]);
    }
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
      who: row['qui']?.toString(),
    );
  }

  @override
  Future<void> markViewed(
    String id,
    DateTime at, {
    ReminderKind kind = ReminderKind.reminder,
  }) async {
    final db = await databaseProvider();
    await db.rawInsert(
      'INSERT INTO reminder_cards (id, kind, viewed_at, updated_at) VALUES (?, ?, ?, ?) ON CONFLICT(id) DO UPDATE SET viewed_at = excluded.viewed_at, updated_at = excluded.updated_at',
      [
        id,
        kind == ReminderKind.invocation ? 'invocation' : 'rappel',
        at.toUtc().millisecondsSinceEpoch,
        at.toUtc().millisecondsSinceEpoch,
      ],
    );
  }

  @override
  Future<void> setKept(
    String id,
    DateTime? at, {
    ReminderKind kind = ReminderKind.reminder,
  }) async {
    final db = await databaseProvider();
    await db.rawInsert(
      'INSERT INTO reminder_cards (id, kind, kept_at, updated_at) VALUES (?, ?, ?, ?) ON CONFLICT(id) DO UPDATE SET kept_at = excluded.kept_at, updated_at = excluded.updated_at',
      [
        id,
        kind == ReminderKind.invocation ? 'invocation' : 'rappel',
        at?.toUtc().millisecondsSinceEpoch,
        DateTime.now().toUtc().millisecondsSinceEpoch,
      ],
    );
  }

  @override
  Future<bool> isKept(String id) async {
    final rows = await (await databaseProvider()).query(
      'reminder_cards',
      columns: ['id'],
      where: 'id = ? AND kept_at IS NOT NULL',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isNotEmpty;
  }
}
