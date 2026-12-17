import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/devine_catalog.dart';

DevineCatalog realCatalog() {
  final manifest =
      jsonDecode(File('docs/quiz/dist/manifest.json').readAsStringSync())
          as Map<String, dynamic>;
  final packs = manifest['packs'] as List;
  final item = packs.cast<Map<String, dynamic>>().firstWhere(
    (pack) => pack['id'] == 'devine',
  );
  final bytes = File('docs/quiz/dist/${item['fichier']}').readAsBytesSync();
  final pack =
      jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, dynamic>;
  return DevineCatalog(
    contentVersion: manifest['version_contenu'] as String,
    excerpts: [
      for (final item
          in (pack['extraits'] as List).cast<Map<String, dynamic>>())
        DevineExcerpt(
          id: item['id'] as String,
          surah: item['sourate'] as int,
          startAyah: item['debut'] as int,
          endAyah: item['fin'] as int,
          level: item['niveau'] as String,
          note: item['note'] as String,
        ),
    ],
  );
}

void main() {
  final catalog = realCatalog();

  test('real pack has 335 excerpts and 29 isolated-letter surahs', () {
    expect(catalog.excerpts, hasLength(335));
    expect(isolatedLetterSurahs, hasLength(29));
    expect(catalog.byId('dv-1-facile')?.surah, 1);
  });

  test('draws fresh excerpts first with distinct surahs and choices', () {
    final played = {
      for (final item in catalog.excerpts.where(
        (item) => item.level == 'facile',
      ))
        item.id,
    }..remove('dv-1-facile');
    final series = drawDevineSeries(
      catalog: catalog,
      level: 'facile',
      listening: true,
      count: 10,
      playedExcerptIds: played,
      random: Random(7),
    );
    expect(series, hasLength(10));
    expect(series.first.excerpt.id, 'dv-1-facile');
    expect(series.map((pick) => pick.excerpt.surah).toSet(), hasLength(10));
    for (final pick in series) {
      expect(pick.choices, hasLength(3));
      expect(pick.choices.toSet(), hasLength(3));
      expect(pick.choices, contains(pick.excerpt.surah));
    }
    for (var i = 1; i < series.length; i++) {
      final previousWrong = series[i - 1].choices
          .where((surah) => surah != series[i - 1].excerpt.surah)
          .toSet();
      final currentWrong = series[i].choices
          .where((surah) => surah != series[i].excerpt.surah)
          .toSet();
      expect(currentWrong.intersection(previousWrong), isEmpty);
    }
  });

  test('reading mode excludes identifying excerpts', () {
    final excluded = catalog.excerpts
        .where((item) => !isReadableDevineExcerpt(item))
        .map((item) => item.id)
        .toList();
    expect(excluded, hasLength(52));
    expect(excluded, contains('dv-36-facile'));
    expect(
      isReadableDevineExcerpt(
        const DevineExcerpt(
          id: 'name-in-text',
          surah: 55,
          startAyah: 1,
          endAyah: 1,
          level: 'facile',
          note: '',
        ),
      ),
      false,
    );
    final series = drawDevineSeries(
      catalog: catalog,
      level: 'facile',
      listening: false,
      count: 10,
      playedExcerptIds: const {},
      random: Random(11),
    );
    expect(series.every((pick) => isReadableDevineExcerpt(pick.excerpt)), true);
  });

  test('two varied strong series promote and a weak series demotes', () {
    final first = nextDevineLevel(
      level: 'facile',
      qualifyingStreak: 0,
      score: 8,
      freshExcerpts: 7,
      promotionScore: 8,
    );
    expect(first, (level: 'facile', qualifyingStreak: 1));
    expect(
      nextDevineLevel(
        level: first.level,
        qualifyingStreak: first.qualifyingStreak,
        score: 9,
        freshExcerpts: 8,
        promotionScore: 8,
      ),
      (level: 'moyen', qualifyingStreak: 0),
    );
    expect(
      nextDevineLevel(
        level: 'moyen',
        qualifyingStreak: 1,
        score: 4,
        freshExcerpts: 10,
        promotionScore: 8,
      ),
      (level: 'facile', qualifyingStreak: 0),
    );
  });
}
