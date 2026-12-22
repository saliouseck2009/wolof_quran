// Acceptance tests of the memorisation (BRIEF-PHASE-5.md, section 8), on
// the real content. Make them pass by fixing the code, never by weakening
// one.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/data/repositories/quiz/memorisation_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/memorisation.dart';

import '../../support/quiz/installed_dist.dart';

void main() {
  late InstalledDist dist;
  late MemoCatalog catalog;
  late MemoGenerator generator;
  late List<String> texts;

  setUpAll(() async {
    dist = await InstalledDist.create(
      packIds: ['regles', 'textes', 'memorisation'],
    );
    catalog = (await MemorisationRepositoryImpl(dist.store).catalog())!;
    generator = MemoGenerator(catalog);
    // What the player can tell apart: the letters, not the pause marks.
    final marks = RegExp('[\u0610-\u061A\u06D6-\u06ED\u0640\\s]');
    texts = [
      for (final verse in catalog.verses)
        quran.getVerse(verse.surah, verse.ayah).replaceAll(marks, ''),
    ];
  });
  tearDownAll(() => dist.dispose());

  MemoZone zone(MemoZoneKind kind, int number) => MemoZone(kind, [number]);

  int at(String ref) => catalog.indexOf(ref)!;

  Set<String> surahsOf(MemoZone zone) => {
    for (final verse in catalog.verses)
      if (zone.contains(verse)) '${verse.surah}',
  };

  test('the zones cover the 6 236 verses', () {
    expect(catalog.verses, hasLength(6236));
    int count(MemoZoneKind kind) =>
        {for (final v in catalog.verses) kind.numberOf(v)}.length;
    expect(count(MemoZoneKind.surah), 114);
    expect(count(MemoZoneKind.juz), 30);
    expect(count(MemoZoneKind.hizb), 60);
    expect(count(MemoZoneKind.quarter), 240);
    final juz = catalog.summary(zone(MemoZoneKind.juz, 30));
    expect((juz.surahs, juz.verses), (37, 564));
  });

  test('« De quelle sourate »: never on the 189 quarters of one surah, the '
      'choices of the zone in Normal', () {
    var single = 0;
    for (var number = 1; number <= 240; number++) {
      final quarter = zone(MemoZoneKind.quarter, number);
      final surahs = surahsOf(quarter);
      final questions = [
        for (var seed = 0; seed < 3; seed++)
          ...generator.draw(quarter, 40, Random(seed), traps: seed == 2),
      ].where((q) => q.format == MemoFormat.surah);
      if (surahs.length == 1) {
        single++;
        expect(questions, isEmpty, reason: '$number');
      }
    }
    expect(single, 189);

    for (final number in [1, 23, 28, 30]) {
      final juz = zone(MemoZoneKind.juz, number);
      final surahs = surahsOf(juz);
      final questions = generator
          .draw(juz, 40, Random(number))
          .where((q) => q.format == MemoFormat.surah);
      if (surahs.length < 3) continue;
      expect(questions, isNotEmpty);
      for (final question in questions) {
        expect(surahs, containsAll(question.refs));
      }
    }
  });

  test('two surahs: the third choice is a neighbour', () {
    const pair = MemoZone(MemoZoneKind.surah, [113, 114]);
    final questions = generator
        .draw(pair, 40, Random(1))
        .where((q) => q.format == MemoFormat.surah);
    expect(questions, isNotEmpty);
    for (final question in questions) {
      expect(question.refs.toSet(), {'112', '113', '114'});
    }
  });

  test('« De quelle sourate » never shows a text found in another surah', () {
    final homes = <String, Set<int>>{};
    for (var i = 0; i < texts.length; i++) {
      (homes[texts[i]] ??= {}).add(catalog.verses[i].surah);
    }
    var asked = 0;
    for (var i = 0; i < texts.length; i++) {
      if (!catalog.canAskSurah(i)) continue;
      asked++;
      expect(homes[texts[i]], hasLength(1), reason: catalog.verses[i].ref);
      expect(catalog.verses[i].identicalElsewhere, isFalse);
      expect(catalog.verses[i].isolatedLetters, isFalse);
    }
    expect(asked, greaterThan(6000));
  });

  test('« Verset suivant » on the 6 236 verses: a single verse can follow '
      'what is shown, never the last of a surah', () {
    // What follows each text, alone and after the verse before it.
    final after = <String, Set<String>>{};
    final afterBoth = <String, Set<String>>{};
    for (var i = 0; i < texts.length; i++) {
      final verse = catalog.verses[i];
      if (verse.ayah == quran.getVerseCount(verse.surah)) continue;
      (after[texts[i]] ??= {}).add(texts[i + 1]);
      if (verse.ayah > 1) {
        (afterBoth['${texts[i - 1]}|${texts[i]}'] ??= {}).add(texts[i + 1]);
      }
    }
    var asked = 0;
    var withContext = 0;
    for (var i = 0; i < texts.length; i++) {
      final cue = catalog.nextCue(i);
      if (cue == MemoNextCue.none) continue;
      final verse = catalog.verses[i];
      asked++;
      expect(
        verse.ayah,
        lessThan(quran.getVerseCount(verse.surah)),
        reason: verse.ref,
      );
      if (cue == MemoNextCue.withPrevious) {
        withContext++;
        expect(
          afterBoth['${texts[i - 1]}|${texts[i]}'],
          hasLength(1),
          reason: verse.ref,
        );
      } else {
        expect(after[texts[i]], hasLength(1), reason: verse.ref);
      }
    }
    expect(asked, greaterThan(6000));
    expect(withContext, greaterThan(100));
    // A refrain with several sequels is never shown alone.
    expect(catalog.nextCue(at('55:13')), isNot(MemoNextCue.alone));
    expect(catalog.nextCue(at('77:15')), isNot(MemoNextCue.alone));
  });

  test('« Verset suivant » on every playable verse, Normal and Pièges: the '
      'right verse, and three different texts', () {
    for (final traps in [false, true]) {
      for (var i = 0; i < texts.length; i++) {
        if (catalog.nextCue(i) == MemoNextCue.none) continue;
        final verse = catalog.verses[i];
        final question = generator.nextQuestion(
          i,
          zone(MemoZoneKind.juz, verse.juz),
          Random(i),
          traps: traps,
        );
        expect(question.refs, hasLength(3), reason: verse.ref);
        expect(question.refs.first, '${verse.surah}:${verse.ayah + 1}');
        final shown = {for (final ref in question.refs) texts[at(ref)]};
        expect(shown, hasLength(3), reason: '${verse.ref} ${question.refs}');
        // What is already on screen is not offered as an answer.
        expect(shown, isNot(contains(texts[i])), reason: verse.ref);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('Normal: the wrong verses come from the zone', () {
    for (final number in [2, 23, 30]) {
      final juz = zone(MemoZoneKind.juz, number);
      for (final question in generator.draw(juz, 40, Random(number))) {
        if (question.format != MemoFormat.next) continue;
        for (final ref in question.refs) {
          expect(juz.contains(catalog.verses[at(ref)]), isTrue);
        }
      }
    }
  });

  test('Pièges: 81:5 is followed by 81:6, against its twin 82:3', () {
    final i = at('81:5');
    final refs = {
      for (var seed = 0; seed < 20; seed++)
        ...generator
            .nextQuestion(
              i,
              zone(MemoZoneKind.juz, 30),
              Random(seed),
              traps: true,
            )
            .refs,
    };
    expect(refs, containsAll(['81:6', '82:3']));
  });

  test('small zones: a shorter series, never the same verse twice', () {
    int size(MemoZone zone) {
      for (final traps in [false, true]) {
        for (var seed = 0; seed < 20; seed++) {
          final drawn = generator.draw(zone, 40, Random(seed), traps: traps);
          expect(drawn, hasLength(min(40, generator.playable(zone).length)));
          expect({for (final q in drawn) q.index}, hasLength(drawn.length));
          for (final question in drawn) {
            expect(zone.contains(catalog.verses[question.index]), isTrue);
            expect(question.refs.toSet(), hasLength(3));
          }
        }
      }
      return generator.playable(zone).length;
    }

    expect(size(zone(MemoZoneKind.surah, 108)), 2);
    expect(size(zone(MemoZoneKind.surah, 112)), 3);
    // The smallest quarter: 9 verses.
    expect(size(zone(MemoZoneKind.quarter, 18)), 8);
    expect(size(zone(MemoZoneKind.juz, 30)), greaterThan(40));
    expect(size(const MemoZone(MemoZoneKind.all, [])), greaterThan(6000));
  });

  test('both formats in about equal shares when the zone allows it', () {
    for (var seed = 0; seed < 50; seed++) {
      final drawn = generator.draw(
        zone(MemoZoneKind.juz, 30),
        20,
        Random(seed),
      );
      final surahs = drawn.where((q) => q.format == MemoFormat.surah).length;
      expect(surahs, inInclusiveRange(8, 12));
    }
  });

  test('a second series leaves the verses of the first for the end', () {
    final juz = zone(MemoZoneKind.juz, 29);
    final first = generator.draw(juz, 40, Random(1));
    final second = generator.draw(
      juz,
      40,
      Random(2),
      avoid: {for (final q in first) catalog.verses[q.index].ref},
    );
    expect(
      {
        for (final q in second) q.index,
      }.intersection({for (final q in first) q.index}),
      isEmpty,
    );
  });

  test('a small zone offers a wider one', () {
    final wider = generator.widen(zone(MemoZoneKind.surah, 112));
    expect(wider, [
      const MemoZone(MemoZoneKind.surah, [111, 112, 113]),
      const MemoZone(MemoZoneKind.juz, [30]),
    ]);
    for (final other in wider) {
      expect(generator.playable(other).length, greaterThanOrEqualTo(5));
    }
  });

  test('a zone survives its text form', () {
    for (final z in [
      const MemoZone(MemoZoneKind.surah, [78, 80]),
      zone(MemoZoneKind.quarter, 233),
      const MemoZone(MemoZoneKind.all, []),
    ]) {
      expect(MemoZone.parse(z.ref), z);
    }
  });
}
