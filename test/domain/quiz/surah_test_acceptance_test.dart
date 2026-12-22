// Acceptance tests of the surah test (BRIEF-PHASE-5.md, section 8), on the
// real content. Make them pass by fixing the code, never by weakening one.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/data/repositories/quiz/epreuve_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/epreuve_catalog.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_test.dart';

import '../../support/quiz/installed_dist.dart';

void main() {
  late InstalledDist dist;
  late EpreuveCatalog catalog;
  const plan = SurahTestPlan(SurahTestRules());

  setUpAll(() async {
    dist = await InstalledDist.create(packIds: ['regles', 'textes', 'epreuve']);
    catalog = await EpreuveRepositoryImpl(dist.store).catalog();
  });
  tearDownAll(() => dist.dispose());

  List<String> refs(int surah) => [
    for (final part in plan.parts(surah, quran.getVerseCount(surah))) part.ref,
  ];

  int count(SurahTestPart part) => plan.questionCount(
    part,
    quran.getVerseCount(part.surah),
    plan.playable(part, catalog).length,
  );

  List<EpreuveReviewQuestion> draw(
    SurahTestPart part,
    int seed, [
    List<EpreuveReviewQuestion> previous = const [],
  ]) => plan.draw(
    part,
    quran.getVerseCount(part.surah),
    catalog,
    Random(seed),
    previous: {for (final q in previous) q.ayah: q.format},
  );

  test('parts: Al-Baqara 5, Ya-Sin 2, An-Najm whole', () {
    expect(refs(2), [
      '2:1-60',
      '2:61-120',
      '2:121-180',
      '2:181-240',
      '2:241-286',
    ]);
    expect(refs(36), ['36:1-60', '36:61-83']);
    expect(refs(53), ['53:1-62']);
    expect(refs(67), ['67:1-30']);
  });

  test('sizes: Al-Mulk 8, Al-Ikhlas 3, Al-Asr 2', () {
    int whole(int surah) =>
        count(plan.parts(surah, quran.getVerseCount(surah)).single);
    expect(whole(67), 8);
    expect(whole(112), 3);
    expect(whole(103), 2);
  });

  test('pass scores: 7 of 8, and no mistake allowed on 4 or less', () {
    int pass(int n) => SurahTestRules.passScore(0.8, n);
    expect(
      [for (var n = 2; n <= 11; n++) pass(n)],
      [
        2, 3, 4, 4, 5, 6, 7, 8, 8, 9, //
      ],
    );
  });

  test('the 114 surahs: the parts cover every verse once, each test has '
      'enough to ask', () {
    var tests = 0;
    for (var surah = 1; surah <= 114; surah++) {
      final verses = quran.getVerseCount(surah);
      final parts = plan.parts(surah, verses);
      tests += parts.length;
      var next = 1;
      for (final part in parts) {
        expect(part.start, next, reason: part.ref);
        next = part.end + 1;
        if (verses > 11) expect(count(part), 8, reason: part.ref);
        expect(count(part), greaterThanOrEqualTo(2), reason: part.ref);
      }
      expect(next, verses + 1);
    }
    expect(tests, 160);
  });

  test('1 000 draws: a verse once, A and B in equal shares', () {
    final parts = [
      for (final surah in [1, 2, 36, 55, 67, 103, 112])
        ...plan.parts(surah, quran.getVerseCount(surah)),
    ];
    for (var seed = 0; seed < 1000; seed++) {
      final part = parts[seed % parts.length];
      final drawn = draw(part, seed);
      expect(drawn, hasLength(count(part)));
      expect({for (final q in drawn) q.ayah}, hasLength(drawn.length));
      expect(drawn.every((q) => part.contains(q.ayah)), isTrue);
      final a = drawn.where((q) => q.format == 'A').length;
      expect((2 * a - drawn.length).abs(), lessThanOrEqualTo(1));
    }
  });

  test('second passage of Ya-Sin: no verse of the first', () {
    for (var seed = 0; seed < 50; seed++) {
      for (final part in plan.parts(36, 83)) {
        final first = draw(part, seed);
        final second = draw(part, seed + 1000, first);
        expect(
          {
            for (final q in second) q.ayah,
          }.intersection({for (final q in first) q.ayah}),
          isEmpty,
        );
      }
    }
  });

  test('second passage of Al-Ikhlas: the same verses in the other format', () {
    final part = plan.parts(112, 4).single;
    final first = draw(part, 1);
    final second = draw(part, 2, first);
    expect({for (final q in second) q.ayah}, {for (final q in first) q.ayah});
    for (final question in second) {
      final before = first.singleWhere((q) => q.ayah == question.ayah);
      expect(question.format, isNot(before.format));
    }
  });

  test('a part with few verses reuses some, in their other format', () {
    // Ar-Rahman 61-78: 8 playable verses for 8 questions.
    final part = plan.parts(55, 78).last;
    final first = draw(part, 1);
    for (final question in draw(part, 2, first)) {
      final before = first.where((q) => q.ayah == question.ayah);
      if (before.isNotEmpty) {
        expect(question.format, isNot(before.single.format));
      }
    }
  });
}
