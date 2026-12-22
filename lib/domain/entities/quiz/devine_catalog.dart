import 'dart:math';

import 'package:quran/quran.dart' as quran;

class DevineExcerpt {
  const DevineExcerpt({
    required this.id,
    required this.surah,
    required this.startAyah,
    required this.endAyah,
    required this.level,
    required this.note,
  });

  final String id;
  final int surah;
  final int startAyah;
  final int endAyah;
  final String level;
  final String note;
}

class DevineCatalog {
  const DevineCatalog({required this.contentVersion, required this.excerpts});

  final String contentVersion;
  final List<DevineExcerpt> excerpts;

  DevineExcerpt? byId(String id) {
    for (final excerpt in excerpts) {
      if (excerpt.id == id) return excerpt;
    }
    return null;
  }
}

/// These surahs begin with isolated letters that can identify the answer.
const isolatedLetterSurahs = <int>{
  2,
  3,
  7,
  10,
  11,
  12,
  13,
  14,
  15,
  19,
  20,
  26,
  27,
  28,
  29,
  30,
  31,
  32,
  36,
  38,
  40,
  41,
  42,
  43,
  44,
  45,
  46,
  50,
  68,
};

final _arabicMarks = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]');
final _arabicSpacing = RegExp(r'[^\u0621-\u064A]+');

String normalizeArabic(String value) => value
    .replaceAll(_arabicMarks, '')
    .replaceAll(RegExp('[إأآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll(_arabicSpacing, ' ')
    .trim();

/// The verses of [excerpt], one after the other.
String devineExcerptText(DevineExcerpt excerpt) => [
  for (var ayah = excerpt.startAyah; ayah <= excerpt.endAyah; ayah++)
    quran.getVerse(excerpt.surah, ayah),
].join(' ');

bool isReadableDevineExcerpt(DevineExcerpt excerpt) {
  if (excerpt.startAyah == 1 && isolatedLetterSurahs.contains(excerpt.surah)) {
    return false;
  }
  final name = normalizeArabic(quran.getSurahNameArabic(excerpt.surah));
  final verses = normalizeArabic(devineExcerptText(excerpt));
  final named = RegExp('(^| )${RegExp.escape(name)}( |\$)').hasMatch(verses);
  return name.isNotEmpty && !named;
}

class DevinePick {
  const DevinePick(this.excerpt, this.choices);
  final DevineExcerpt excerpt;
  final List<int> choices;
}

/// Draws fresh excerpts first, with one surah per series.
List<DevinePick> drawDevineSeries({
  required DevineCatalog catalog,
  required String level,
  required bool listening,
  required int count,
  required Set<String> playedExcerptIds,
  required Random random,
}) {
  final pool = catalog.excerpts
      .where(
        (excerpt) =>
            excerpt.level == level &&
            (listening || isReadableDevineExcerpt(excerpt)),
      )
      .toList();
  final fresh =
      pool.where((item) => !playedExcerptIds.contains(item.id)).toList()
        ..shuffle(random);
  final seen = pool.where((item) => playedExcerptIds.contains(item.id)).toList()
    ..shuffle(random);
  final chosen = <DevineExcerpt>[];
  final surahs = <int>{};
  for (final item in [...fresh, ...seen]) {
    if (surahs.add(item.surah)) chosen.add(item);
    if (chosen.length == count) break;
  }
  if (chosen.length < count) throw StateError('Not enough Devine excerpts');

  final result = <DevinePick>[];
  var previousWrong = <int>{};
  for (final excerpt in chosen) {
    final choices = devineChoicesFor(
      excerpt,
      random,
      previousWrong: previousWrong,
    );
    previousWrong = choices.where((surah) => surah != excerpt.surah).toSet();
    result.add(DevinePick(excerpt, choices));
  }
  return result;
}

/// Reuses the same plausible distractors in a game and in revision.
List<int> devineChoicesFor(
  DevineExcerpt excerpt,
  Random random, {
  Set<int> previousWrong = const {},
}) {
  final surahLength = quran.getVerseCount(excerpt.surah);
  final juz = quran.getJuzNumber(excerpt.surah, excerpt.startAyah);
  final related = [
    for (var surah = 1; surah <= 114; surah++)
      if (surah != excerpt.surah &&
          (quran.getJuzNumber(surah, 1) == juz ||
              (quran.getVerseCount(surah) - surahLength).abs() <=
                  max(5, surahLength ~/ 3)))
        surah,
  ]..shuffle(random);
  final alternatives = [
    ...related.where((surah) => !previousWrong.contains(surah)),
    ...related.where(previousWrong.contains),
    for (var surah = 1; surah <= 114; surah++)
      if (surah != excerpt.surah && !related.contains(surah)) surah,
  ];
  return [excerpt.surah, ...alternatives.take(2)]..shuffle(random);
}

const devineLevels = ['facile', 'moyen', 'difficile'];

/// Two varied strong series promote; a score below five demotes.
({String level, int qualifyingStreak}) nextDevineLevel({
  required String level,
  required int qualifyingStreak,
  required int score,
  required int freshExcerpts,
  required int promotionScore,
}) {
  final index = devineLevels.indexOf(level);
  if (index < 0) throw ArgumentError.value(level, 'level');
  if (score < 5 && index > 0) {
    return (level: devineLevels[index - 1], qualifyingStreak: 0);
  }
  final nextStreak = score >= promotionScore && freshExcerpts >= 7
      ? qualifyingStreak + 1
      : 0;
  if (nextStreak >= 2 && index < devineLevels.length - 1) {
    return (level: devineLevels[index + 1], qualifyingStreak: 0);
  }
  return (level: level, qualifyingStreak: nextStreak);
}
