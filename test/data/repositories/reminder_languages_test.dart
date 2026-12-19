import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wolof_quran/data/datasources/database_helper.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_store.dart';
import 'package:wolof_quran/data/repositories/reminder_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/installed_quiz_content.dart';
import 'package:wolof_quran/domain/entities/reminders/reminder_card.dart';

/// R9: the cards in French, English and Arabic, from the `<field>_<lang>`
/// translations merged into the packs by build_content.py.
void main() {
  late Directory root;
  late Database db;
  late ReminderRepositoryImpl repository;

  setUp(() async {
    sqfliteFfiInit();
    root = await Directory.systemTemp.createTemp('reminder_languages');
    db = await DatabaseHelper.openForTesting(
      databaseFactoryFfi,
      p.join(root.path, 'app.db'),
    );
    final store = QuizContentStore(
      () async => Directory(p.join(root.path, 'content')),
    );
    await store.writeCurrent(
      InstalledQuizContent(
        contentVersion: 'v',
        withdrawals: {},
        packIds: ['rappels', 'invocations'],
        installedAt: DateTime.utc(2027),
      ),
    );
    await store.versionDir('v');
    await (await store.packFile('v', 'rappels')).writeAsString(
      jsonEncode({
        'rappels': [
          {
            'id': 'r-094-005',
            'sourate': 94,
            'verset_debut': 5,
            'verset_fin': 6,
            'type': 'espérance',
            'theme': 'esperance_et_reconfort',
            'titre': 'La facilité avec la difficulté',
            'titre_en': 'Ease comes with hardship',
            'titre_ar': 'مع العسر يسر',
            'ar': 'فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
            'fr': 'A côté de la difficulté est, certes, une facilité !',
            'contexte': null,
          },
        ],
      }),
    );
    await (await store.packFile('v', 'invocations')).writeAsString(
      jsonEncode({
        'invocations': [
          {
            'id': 'd-007-023',
            'sourate': 7,
            'verset_debut': 23,
            'verset_fin': 23,
            'autres_references': ['23:39'],
            'qui': 'Adam et son épouse',
            'qui_en': 'Adam and his wife',
            'qui_ar': 'آدم وزوجه',
            'theme': 'pardon_et_misericorde',
            'titre': 'Reconnaître sa faute',
            'titre_en': 'Admit the wrong',
            'titre_ar': 'الاعتراف بالظلم',
            'ar_verset': 'قَالَا رَبَّنَا ظَلَمْنَآ أَنفُسَنَا',
            'fr_verset': 'Tous deux dirent : « Ô notre Seigneur ! »',
            'ar_invocation': 'رَبَّنَا ظَلَمْنَآ أَنفُسَنَا',
            'fr_invocation': 'Ô notre Seigneur !',
            'invocation_en': 'Our Lord, we have wronged ourselves.',
            'contexte': null,
          },
        ],
      }),
    );
    repository = ReminderRepositoryImpl(
      databaseHelper: DatabaseHelper(),
      contentStore: store,
      installedVersion: () async => 'v',
      databaseProvider: () async => db,
      englishVerses: (surah, start, end) => 'EN $surah:$start-$end',
    );
  });

  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  Future<ReminderCard> reminder(String locale) async => (await repository.feed(
    localDate: '2027-01-01',
    locale: locale,
    kind: ReminderKind.reminder,
  )).single;

  Future<ReminderCard> invocation(String locale) async =>
      (await repository.feed(
        localDate: '2027-01-01',
        locale: locale,
        kind: ReminderKind.invocation,
      )).single;

  test('French: the source fields', () async {
    final card = await reminder('fr');
    expect(card.title, 'La facilité avec la difficulté');
    expect(card.translation, startsWith('A côté'));
    final dua = await invocation('fr');
    expect(dua.who, 'Adam et son épouse');
    expect(dua.translation, 'Ô notre Seigneur !');
    expect(dua.isPartial, isTrue);
    expect(dua.fullTranslation, startsWith('Tous deux'));
    expect(dua.otherReferences, ['23:39']);
  });

  test('English: translated titles, English verses, partial invocation '
      'translated on its own', () async {
    final card = await reminder('en');
    expect(card.title, 'Ease comes with hardship');
    expect(card.translation, 'EN 94:5-6');
    final dua = await invocation('en');
    expect(dua.title, 'Admit the wrong');
    expect(dua.who, 'Adam and his wife');
    expect(dua.translation, 'Our Lord, we have wronged ourselves.');
    expect(dua.fullTranslation, 'EN 7:23-23');
  });

  test('Arabic: Arabic titles, the Quranic text alone', () async {
    final card = await reminder('ar');
    expect(card.title, 'مع العسر يسر');
    expect(card.translation, isEmpty);
    final dua = await invocation('ar');
    expect(dua.who, 'آدم وزوجه');
    expect(dua.translation, isEmpty);
    expect(dua.arabic, 'رَبَّنَا ظَلَمْنَآ أَنفُسَنَا');
  });

  test('the content built by build_content.py carries every translation', () {
    final dist = Directory('docs/quiz/dist');
    final manifest =
        jsonDecode(File(p.join(dist.path, 'manifest.json')).readAsStringSync())
            as Map<String, dynamic>;
    Map<String, dynamic> pack(String id) {
      final entry = (manifest['packs'] as List).cast<Map>().firstWhere(
        (pack) => pack['id'] == id,
      );
      final bytes = File(
        p.join(dist.path, entry['fichier'] as String),
      ).readAsBytesSync();
      return jsonDecode(utf8.decode(gzip.decode(bytes)))
          as Map<String, dynamic>;
    }

    for (final row in (pack('rappels')['rappels'] as List).cast<Map>()) {
      expect(row['titre_en'], isA<String>(), reason: '${row['id']}');
      expect(row['titre_ar'], isA<String>(), reason: '${row['id']}');
    }
    for (final row
        in (pack('invocations')['invocations'] as List).cast<Map>()) {
      for (final field in ['titre_en', 'titre_ar', 'qui_en', 'qui_ar']) {
        expect(row[field], isA<String>(), reason: '${row['id']} $field');
      }
      if (row['ar_invocation'] != row['ar_verset']) {
        expect(row['invocation_en'], isA<String>(), reason: '${row['id']}');
      }
    }
  });
}
