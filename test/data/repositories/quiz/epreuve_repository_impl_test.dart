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

  for (final (language, count) in [('fr', 35), ('en', 65)]) {
    test('drops the questions with two equal answers, in $language', () async {
      final french = (pack['textes_fr'] as Map).cast<String, String>();
      final texts = language == 'en' ? englishVerses : french;
      final marks = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
      final plain = {
        for (final MapEntry(:key, :value) in texts.entries)
          key: value.toLowerCase().replaceAll(marks, ' ').trim(),
      };

      final catalog = await EpreuveRepositoryImpl(
        store,
        language: () async => language,
      ).catalog();

      for (final question in catalog.questions) {
        expect(
          {for (final ref in question.choices) plain[ref]},
          hasLength(question.choices.length),
          reason: question.id,
        );
      }
      expect(
        (pack['questions'] as List).length - catalog.questions.length,
        count,
      );
      expect(catalog.translations, texts);
      // « Louange à Allah… » (1:2) and « et louange à Allah… » (37:182).
      expect(catalog.byId('s1-v2-A'), isNull);
      expect(catalog.byId('s1-v2-B'), isNull);
      // The same Arabic but for its « and », translated in other words.
      expect(catalog.byId('s26-v46-A'), isNull);
      // « cette victoire » and « cette promesse »: two answers.
      expect(catalog.byId('s32-v28-A'), isNotNull);
    });
  }

  test('a big pack is read away from the screens, a small one here', () async {
    final here = Isolate.current.hashCode;

    expect(await store.parsePack('v1', 'epreuve', _isolate), isNot(here));
    expect(await store.parsePack('v1', 'regles', _isolate), here);
  });
}

int _isolate(Map<String, dynamic> json) => Isolate.current.hashCode;
