import 'dart:math';
import 'package:sqflite/sqflite.dart';
import '../../domain/entities/reminders/reminder_card.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../datasources/database_helper.dart';
import '../datasources/quiz/quiz_content_store.dart';
import '../datasources/quiz/quiz_schema.dart';

class ReminderRepositoryImpl implements ReminderRepository {
  final DatabaseHelper databaseHelper;
  final QuizContentStore contentStore;
  final Random random;
  final Future<String?> Function() installedVersion;
  final Future<Database> Function() databaseProvider;

  /// English translation of verses `start` to `end` of a surah, joined.
  final String Function(int surah, int start, int end)? englishVerses;

  ReminderRepositoryImpl({
    required this.databaseHelper,
    required this.contentStore,
    required this.installedVersion,
    Future<Database> Function()? databaseProvider,
    Random? random,
    this.englishVerses,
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
      QuizSchema.reminderDaily,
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
      QuizSchema.reminderDaily,
      orderBy: 'local_date DESC',
      limit: 3,
    );
    final recentThemes = dailyHistory.map((r) => '${r['theme']}').toSet();
    final dailyIds = (await db.query(
      QuizSchema.reminderDaily,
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
    await db.insert(QuizSchema.reminderDaily, {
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

  /// The card in [locale]. Translated fields come as `<field>_<locale>`
  /// (`titre_en`); French is the source. In English the verses come from
  /// [englishVerses]; in Arabic the Quranic text stands alone.
  ReminderCard _parse(
    Map row,
    String locale, [
    ReminderKind kind = ReminderKind.reminder,
  ]) {
    String? field(String key) {
      final value = locale == 'fr' ? row[key] : row['${key}_$locale'];
      if (value is String && value.isNotEmpty) return value;
      return null;
    }

    final surah = row['sourate'] as int;
    final start = row['verset_debut'] as int;
    final end = (row['verset_fin'] as int?) ?? start;
    String verses() => switch (locale) {
      'ar' => '',
      'en' => englishVerses?.call(surah, start, end) ?? '',
      _ => '${row[kind == ReminderKind.invocation ? 'fr_verset' : 'fr'] ?? ''}',
    };
    final invocation = kind == ReminderKind.invocation;
    final arabic = invocation
        ? '${row['ar_invocation'] ?? row['ar_verset'] ?? ''}'
        : '${row['ar'] ?? ''}';
    final fullArabic = invocation ? '${row['ar_verset'] ?? arabic}' : null;
    final partial = invocation && fullArabic != arabic;
    final translation = !invocation
        ? verses()
        : switch (locale) {
            'ar' => '',
            'fr' => '${row['fr_invocation'] ?? row['fr_verset'] ?? ''}',
            _ => partial ? (field('invocation') ?? '') : verses(),
          };
    return ReminderCard(
      id: '${row['id']}',
      kind: kind,
      surah: surah,
      startAyah: start,
      endAyah: end,
      theme: '${row['theme'] ?? ''}',
      type: '${row['type'] ?? ''}',
      title: field('titre') ?? '${row['titre'] ?? ''}',
      arabic: arabic,
      translation: translation,
      context: field('contexte'),
      who: field('qui'),
      fullArabic: fullArabic,
      fullTranslation: invocation ? verses() : null,
      otherReferences: [
        for (final ref in (row['autres_references'] as List? ?? const []))
          '$ref',
      ],
    );
  }

  @override
  Future<void> markViewed(
    String id,
    DateTime at, {
    ReminderKind kind = ReminderKind.reminder,
  }) => _saveState(id, kind, {'viewed_at': at.toUtc().millisecondsSinceEpoch});

  @override
  Future<void> setKept(
    String id,
    DateTime? at, {
    ReminderKind kind = ReminderKind.reminder,
  }) => _saveState(id, kind, {'kept_at': at?.toUtc().millisecondsSinceEpoch});

  /// Creates the row of the card when missing, then updates it: no UPSERT,
  /// which the sqlite of Android 10 and older does not know.
  Future<void> _saveState(
    String id,
    ReminderKind kind,
    Map<String, Object?> values,
  ) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final db = await databaseProvider();
    await db.transaction((txn) async {
      await txn.insert('reminder_cards', {
        'id': id,
        'kind': kind == ReminderKind.invocation ? 'invocation' : 'rappel',
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await txn.update(
        'reminder_cards',
        {...values, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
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
