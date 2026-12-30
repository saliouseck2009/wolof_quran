import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/english_verses.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_store.dart';
import 'package:wolof_quran/data/repositories/quiz/epreuve_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/installed_quiz_content.dart';

void main() {
  late Directory root;
  late QuizContentStore store;
  late Map<String, dynamic> pack;

  setUp(() async {
    root = Directory.systemTemp.createTempSync('epreuve');
    addTearDown(() => root.deleteSync(recursive: true));
    store = QuizContentStore(() async => root);
    final hosted = Directory('docs/quiz/dist/packs')
        .listSync()
        .whereType<File>()
        .firstWhere((file) => file.path.contains('/epreuve-'));
    final json = gzip.decode(hosted.readAsBytesSync());
    pack = jsonDecode(utf8.decode(json)) as Map<String, dynamic>;
    await store.versionDir('v1');
    (await store.packFile('v1', 'epreuve')).writeAsBytesSync(json);
    (await store.packFile('v1', 'regles')).writeAsStringSync('{"a": 1}');
    await store.writeCurrent(
      InstalledQuizContent(
        contentVersion: 'v1',
        withdrawals: const {},
        packIds: const ['epreuve', 'regles'],
        installedAt: DateTime.utc(2026),
      ),
    );
  });

  for (final language in ['fr', 'en']) {
    test('drops the questions with two equal answers, in $language', () async {
      final french = (pack['textes_fr'] as Map).cast<String, String>();
      final texts = language == 'en' ? englishVerses : french;
      final marks = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
      final plain = {
        for (final MapEntry(:key, :value) in texts.entries)
          key: value.toLowerCase().replaceAll(marks, ' ').trim(),
      };
      final expected = [
        for (final question in (pack['questions'] as List).cast<Map>())
          if ({for (final ref in question['c'] as List) plain[ref]}.length ==
              (question['c'] as List).length)
            question['id'],
      ];

      final catalog = await EpreuveRepositoryImpl(
        store,
        language: () async => language,
      ).catalog();

      expect([for (final question in catalog.questions) question.id], expected);
      expect(catalog.translations, texts);
    });
  }

  test('a big pack is read away from the screens, a small one here', () async {
    final here = Isolate.current.hashCode;

    expect(await store.parsePack('v1', 'epreuve', _isolate), isNot(here));
    expect(await store.parsePack('v1', 'regles', _isolate), here);
  });
}

int _isolate(Map<String, dynamic> json) => Isolate.current.hashCode;
