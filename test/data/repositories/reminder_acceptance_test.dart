// Acceptance tests for the reminder rules of BRIEF-PHASE-4.md (Q5, Q6, R5),
// written by the reviewer. They describe the expected behaviour: make them
// pass by fixing the code, never by weakening a test.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wolof_quran/data/datasources/database_helper.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_store.dart';
import 'package:wolof_quran/data/repositories/reminder_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/installed_quiz_content.dart';
import 'package:wolof_quran/domain/entities/reminders/reminder_card.dart';

const _version = 'acceptance';
const _themes = ['t0', 't1', 't2', 't3'];

/// 40 reminders, 10 per theme, plus 4 warnings (`mise_en_garde`).
List<Map<String, Object?>> _reminders() => [
  for (var i = 0; i < 40; i++)
    {
      'id': 'r$i',
      'sourate': 2,
      'verset_debut': i + 1,
      'verset_fin': i + 1,
      'type': 'conseil',
      'theme': _themes[i % 4],
      'titre': 'R$i',
      'ar': 'A',
      'fr': 'F',
    },
  for (var i = 0; i < 4; i++)
    {
      'id': 'w$i',
      'sourate': 3,
      'verset_debut': i + 1,
      'verset_fin': i + 1,
      'type': 'mise_en_garde',
      'theme': _themes[i],
      'titre': 'W$i',
      'ar': 'A',
      'fr': 'F',
    },
];

List<Map<String, Object?>> _invocations() => [
  for (var i = 0; i < 6; i++)
    {
      'id': 'd$i',
      'sourate': 2,
      'verset_debut': 200 + i,
      'verset_fin': 200 + i,
      'autres_references': <Object>[],
      'qui': 'les croyants',
      'theme': i.isEven ? 'pardon_et_misericorde' : 'protection',
      'titre': 'D$i',
      'ar_verset': 'A',
      'fr_verset': 'F',
      'ar_invocation': 'A',
      'fr_invocation': 'F',
    },
];

String _date(int day) => DateTime.utc(
  2027,
  1,
  1,
).add(Duration(days: day)).toIso8601String().substring(0, 10);

void main() {
  late Directory root;
  late String dbPath;
  late Database db;
  late QuizContentStore store;

  ReminderRepositoryImpl repository(Database database, {int seed = 7}) =>
      ReminderRepositoryImpl(
        databaseHelper: DatabaseHelper(),
        contentStore: store,
        installedVersion: () async => _version,
        databaseProvider: () async => database,
        random: Random(seed),
      );

  Future<Database> openDb() =>
      DatabaseHelper.openForTesting(databaseFactoryFfi, dbPath);

  setUp(() async {
    sqfliteFfiInit();
    root = await Directory.systemTemp.createTemp('reminder_acceptance');
    dbPath = p.join(root.path, 'app.db');
    db = await openDb();
    store = QuizContentStore(
      () async => Directory(p.join(root.path, 'content')),
    );
    await store.writeCurrent(
      InstalledQuizContent(
        contentVersion: _version,
        withdrawals: {},
        packIds: ['rappels', 'invocations'],
        installedAt: DateTime.utc(2027, 1, 1),
      ),
    );
    await store.versionDir(_version);
    await (await store.packFile(
      _version,
      'rappels',
    )).writeAsString(jsonEncode({'rappels': _reminders()}));
    await (await store.packFile(
      _version,
      'invocations',
    )).writeAsString(jsonEncode({'invocations': _invocations()}));
  });

  tearDown(() async {
    if (db.isOpen) await db.close();
    await root.delete(recursive: true);
  });

  group('daily reminder (Q5)', () {
    test('30 days: stable within a day, never a warning, no repeat, '
        'no theme of the 3 previous days', () async {
      final repo = repository(db);
      final picked = <ReminderCard>[];
      for (var day = 0; day < 30; day++) {
        final card = await repo.dailyReminder(
          localDate: _date(day),
          locale: 'fr',
        );
        expect(card, isNotNull, reason: 'day $day');
        final again = await repo.dailyReminder(
          localDate: _date(day),
          locale: 'fr',
        );
        expect(again!.id, card!.id, reason: 'same card all day ($day)');
        expect(card.id.startsWith('w'), isFalse, reason: 'no warning');
        picked.add(card);
      }
      final ids = picked.map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length, reason: 'no repeat: $ids');
      for (var day = 1; day < picked.length; day++) {
        final previous = picked
            .sublist(max(0, day - 3), day)
            .map((c) => c.theme)
            .toSet();
        expect(
          previous.contains(picked[day].theme),
          isFalse,
          reason: 'day $day theme ${picked[day].theme} after $previous',
        );
      }
    });

    test('the draw is random, not the order of the pack', () async {
      final first = <String>[];
      for (final seed in [1, 2, 3, 4, 5]) {
        await db.delete('reminder_daily');
        await db.delete('reminder_cards');
        final card = await repository(
          db,
          seed: seed,
        ).dailyReminder(localDate: _date(0), locale: 'fr');
        first.add(card!.id);
      }
      expect(first.toSet().length, greaterThan(1), reason: '$first');
    });

    test('all seen: the least recently seen comes back', () async {
      final repo = repository(db);
      var at = DateTime.utc(2026, 1, 1);
      for (final row in _reminders()) {
        at = at.add(const Duration(minutes: 1));
        await repo.markViewed('${row['id']}', at);
      }
      final card = await repo.dailyReminder(localDate: _date(0), locale: 'fr');
      // r0 to r3 were seen first; r0..r3 cover the four themes.
      expect(['r0', 'r1', 'r2', 'r3'], contains(card!.id));
    });
  });

  group('feed (Q6)', () {
    test('keeps warnings and starts with the daily reminder', () async {
      final repo = repository(db);
      final daily = await repo.dailyReminder(localDate: _date(0), locale: 'fr');
      final feed = await repo.feed(
        localDate: _date(0),
        locale: 'fr',
        kind: ReminderKind.reminder,
      );
      expect(feed.first.id, daily!.id);
      expect(feed.length, 44);
      expect(feed.where((c) => c.id.startsWith('w')).length, 4);
    });

    test('unseen cards alternate themes', () async {
      final feed = await repository(
        db,
      ).feed(localDate: _date(0), locale: 'fr', kind: ReminderKind.reminder);
      for (var i = 1; i < 16; i++) {
        expect(
          feed[i].theme,
          isNot(feed[i - 1].theme),
          reason: 'cards ${i - 1} and $i: ${feed.take(16).map((c) => c.theme)}',
        );
      }
    });

    test('seen cards come after unseen ones, oldest first', () async {
      final repo = repository(db);
      await repo.markViewed('r5', DateTime.utc(2026, 1, 2));
      await repo.markViewed('r6', DateTime.utc(2026, 1, 1));
      final feed = await repo.feed(
        localDate: _date(0),
        locale: 'fr',
        kind: ReminderKind.reminder,
      );
      final ids = feed.map((c) => c.id).toList();
      expect(ids.sublist(ids.length - 2), ['r6', 'r5']);
    });
  });

  group('favorites (R5)', () {
    test('a kept invocation and a kept reminder survive a reopened '
        'database, newest first', () async {
      final repo = repository(db);
      await repo.setKept('r9', DateTime.utc(2027, 1, 1, 8));
      await repo.setKept(
        'd3',
        DateTime.utc(2027, 1, 1, 9),
        kind: ReminderKind.invocation,
      );
      await db.close();
      db = await openDb();
      final favorites = await repository(db).favorites(locale: 'fr');
      expect(favorites.map((c) => c.id), ['d3', 'r9']);
      expect(favorites.first.kind, ReminderKind.invocation);
      expect(favorites.first.who, 'les croyants');
    });

    test('un-keeping removes the card from the favorites', () async {
      final repo = repository(db);
      await repo.setKept('r9', DateTime.utc(2027, 1, 1));
      await repo.setKept('r9', null);
      expect(await repo.favorites(locale: 'fr'), isEmpty);
    });
  });

  test('a database already at v8 without reminder_daily gets it', () async {
    await db.execute('DROP TABLE IF EXISTS reminder_daily');
    await db.close();
    db = await openDb();
    final card = await repository(
      db,
    ).dailyReminder(localDate: _date(0), locale: 'fr');
    expect(card, isNotNull);
  });
}
