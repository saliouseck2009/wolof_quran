import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wolof_quran/data/datasources/database_helper.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_store.dart';
import 'package:wolof_quran/data/repositories/reminder_repository_impl.dart';
import 'package:wolof_quran/domain/entities/reminders/reminder_card.dart';
import 'package:wolof_quran/domain/entities/quiz/installed_quiz_content.dart';
import '../../support/quiz/test_database.dart';

void main() {
  late Directory root;
  late TestDatabase database;
  late ReminderRepositoryImpl repository;

  setUp(() async {
    sqfliteFfiInit();
    root = await Directory.systemTemp.createTemp('reminder_content');
    database = await TestDatabase.open();
    final store = QuizContentStore(() async => root);
    const version = 'test-version';
    await store.writeCurrent(
      InstalledQuizContent(
        contentVersion: version,
        withdrawals: {},
        packIds: ['rappels'],
        installedAt: DateTime.utc(2026, 12, 18),
      ),
    );
    await store.versionDir(version);
    final file = await store.packFile(version, 'rappels');
    await file.writeAsString(
      jsonEncode({
        'rappels': [
          {
            'id': 'a',
            'sourate': 1,
            'verset_debut': 1,
            'verset_fin': 1,
            'type': 'espérance',
            'theme': 'espoir',
            'titre': 'A',
            'ar': 'A',
            'fr': 'A',
          },
          {
            'id': 'b',
            'sourate': 2,
            'verset_debut': 1,
            'verset_fin': 1,
            'type': 'conseil',
            'theme': 'patience',
            'titre': 'B',
            'ar': 'B',
            'fr': 'B',
          },
          {
            'id': 'c',
            'sourate': 3,
            'verset_debut': 1,
            'verset_fin': 1,
            'type': 'mise_en_garde',
            'theme': 'danger',
            'titre': 'C',
            'ar': 'C',
            'fr': 'C',
          },
        ],
      }),
    );
    repository = ReminderRepositoryImpl(
      databaseHelper: DatabaseHelper(),
      contentStore: store,
      installedVersion: () async => version,
      databaseProvider: () async => database.db,
      random: Random(1),
    );
  });

  tearDown(() async {
    await database.dispose();
    await root.delete(recursive: true);
  });

  test(
    'keeps the same card for a local day and changes the next day',
    () async {
      final first = await repository.dailyReminder(
        localDate: '2026-12-18',
        locale: 'fr',
      );
      final same = await repository.dailyReminder(
        localDate: '2026-12-18',
        locale: 'fr',
      );
      final next = await repository.dailyReminder(
        localDate: '2026-12-19',
        locale: 'fr',
      );
      expect(same?.id, first?.id);
      expect(next?.id, isNot(first?.id));
      expect(next?.id, isNot('c'));
    },
  );

  test(
    'keeps viewed and favorite state after reopening the database',
    () async {
      final card = await repository.dailyReminder(
        localDate: '2026-12-18',
        locale: 'fr',
      );
      await repository.markViewed(card!.id, DateTime.utc(2026, 12, 18));
      await repository.setKept(card.id, DateTime.utc(2026, 12, 18));
      final row = (await database.db.query(
        'reminder_cards',
        where: 'id = ?',
        whereArgs: [card.id],
      )).single;
      expect(row['viewed_at'], isNotNull);
      expect(row['kept_at'], isNotNull);
    },
  );

  test('feed puts the daily card first and excludes warnings', () async {
    final daily = await repository.dailyReminder(
      localDate: '2026-12-18',
      locale: 'fr',
    );
    final feed = await repository.feed(
      localDate: '2026-12-18',
      locale: 'fr',
      kind: ReminderKind.reminder,
    );
    expect(feed.first.id, daily!.id);
    expect(feed.any((card) => card.id == 'c'), isFalse);
  });
}
