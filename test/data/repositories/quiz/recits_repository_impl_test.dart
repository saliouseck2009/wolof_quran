import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wolof_quran/data/models/quiz/recits_pack_model.dart';
import 'package:wolof_quran/data/repositories/quiz/recits_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/installed_quiz_content.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_content_unavailable.dart';
import 'package:wolof_quran/domain/entities/quiz/recits_catalog.dart';

import '../../../support/quiz/installed_dist.dart';

const _withdrawn = {
  'nuh-N09-v2',
  'adam-AD04-v2',
  'musa-MS13-v2',
  'luqman-L03-v2',
  'luqman-L10-v2',
};

void main() {
  late InstalledDist dist;
  late RecitsCatalog catalog;

  setUpAll(() async {
    dist = await InstalledDist.create();
    catalog = await RecitsRepositoryImpl(dist.store).catalog();
  });

  tearDownAll(() => dist.dispose());

  test('loads the 18 stories, 33 rounds and 280 questions', () {
    expect(catalog.recits, hasLength(18));
    expect(catalog.manches, hasLength(33));
    expect(catalog.packQuestionCount, 280);
    expect(catalog.questions, hasLength(275));
    expect(
      catalog.recits.map((recit) => recit.order),
      orderedEquals([for (var i = 1; i <= 18; i++) i]),
    );
  });

  test('withdrawn questions are never returned', () {
    for (final id in _withdrawn) {
      expect(catalog.question(id), isNull, reason: id);
      expect(catalog.questions.where((q) => q.id == id), isEmpty, reason: id);
    }
    expect(catalog.variantsOf('musa-MS13').map((q) => q.id), ['musa-MS13-v1']);
    expect(catalog.variantsOf('musa-MS05').map((q) => q.id), [
      'musa-MS05-v1',
      'musa-MS05-v2',
    ]);
  });

  test('every round has as many variant 1 questions as announced', () {
    for (final manche in catalog.manches) {
      final questions = catalog.roundQuestions(manche.id);
      expect(questions, hasLength(manche.questionCount), reason: manche.id);
      expect(questions.every((q) => q.variant == 1), isTrue);
    }
    for (final recit in catalog.recits) {
      final manches = catalog.manchesOf(recit.id);
      expect(manches, hasLength(recit.mancheIds.length), reason: recit.id);
      expect(
        manches.fold<int>(0, (sum, m) => sum + m.questionCount),
        recit.questionCount,
        reason: recit.id,
      );
    }
  });

  test('the story of Musa: 3 rounds, 13 questions, 9 stars', () {
    final musa = catalog.recit('musa')!;
    expect(musa.nameAr, 'موسى');
    expect(musa.surahs, [7, 20, 26, 28]);
    expect(musa.maxStars, 9);
    expect(musa.questionCount, 13);

    final manches = catalog.manchesOf('musa');
    expect(manches.map((m) => m.id), ['m-musa-1', 'm-musa-2', 'm-musa-3']);
    expect(manches.map((m) => m.title), [
      'L’enfance de Musa',
      'Musa face à Pharaon',
      'La sortie d’Égypte',
    ]);
    expect(catalog.roundQuestions('m-musa-1').map((q) => q.factId), [
      'musa-MS01',
      'musa-MS02',
      'musa-MS03',
      'musa-MS04',
    ]);
    expect(catalog.roundQuestions('m-musa-2').map((q) => q.factId), [
      for (var i = 5; i <= 9; i++) 'musa-MS0$i',
    ]);
    expect(catalog.roundQuestions('m-musa-3').map((q) => q.factId), [
      'musa-MS10',
      'musa-MS11',
      'musa-MS12',
      'musa-MS13',
    ]);
  });

  test('choices are not shuffled in the pack: 184 of 280 start right', () {
    final json =
        jsonDecode(
              File(
                p.join(
                  dist.root.path,
                  'quiz',
                  catalog.contentVersion,
                  'recits.json',
                ),
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final all = RecitsPackModel.fromJson(
      json,
      contentVersion: catalog.contentVersion,
      withdrawals: const {},
    );
    expect(all.questions, hasLength(280));
    expect(all.questions.where((q) => q.correctIndex == 0), hasLength(184));
    expect(
      all.questions.every((q) => q.choices.length == 3 && q.correctIndex >= 0),
      isTrue,
    );
  });

  test('a question without hint has none; every verse has its French', () {
    expect(catalog.question('luqman-L09-v2')!.hint, isNull);
    expect(catalog.questions.where((q) => q.hint == null), hasLength(1));

    for (final question in catalog.questions) {
      final link = question.link;
      for (var ayah = link.ayah; ayah <= link.ayahEnd; ayah++) {
        expect(
          catalog.frenchVerse(link.surah, ayah),
          isNotNull,
          reason: '${question.id} ${link.surah}:$ayah',
        );
      }
      final hint = question.hint;
      if (hint != null) {
        expect(catalog.frenchVerse(hint.surah, hint.ayah), isNotNull);
      }
    }
    expect(
      catalog.frenchVerse(28, 9),
      startsWith('Et la femme de Pharaon dit'),
    );
  });

  test('keeps the parsed pack until another version is installed', () async {
    final repository = RecitsRepositoryImpl(dist.store);
    final first = await repository.catalog();
    expect(identical(await repository.catalog(), first), isTrue);

    // Install the same files under another version name.
    final current = (await dist.store.readCurrent())!;
    final next = Directory(p.join(dist.root.path, 'quiz', 'next'));
    await next.create();
    for (final id in current.packIds) {
      await (await dist.store.packFile(
        current.contentVersion,
        id,
      )).copy(p.join(next.path, '$id.json'));
    }
    await dist.store.writeCurrent(
      InstalledQuizContent(
        contentVersion: 'next',
        withdrawals: current.withdrawals,
        packIds: current.packIds,
        installedAt: current.installedAt,
      ),
    );
    addTearDown(() => dist.store.writeCurrent(current));

    final reloaded = await repository.catalog();
    expect(reloaded.contentVersion, 'next');
    expect(identical(reloaded, first), isFalse);
  });

  test('not installed: QuizContentUnavailable', () async {
    final empty = await InstalledDist.empty();
    addTearDown(empty.dispose);

    await expectLater(
      RecitsRepositoryImpl(empty.store).catalog(),
      throwsA(isA<QuizContentUnavailable>()),
    );
  });
}
