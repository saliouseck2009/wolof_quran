import 'dart:math';

import 'package:equatable/equatable.dart';

import 'epreuve_catalog.dart';
import 'quiz_rules.dart';

/// The verses a surah test is about: the whole surah, or a part of a long
/// one. Known by its verses, as the size of the parts can change.
class SurahTestPart extends Equatable {
  final int surah;
  final int start;
  final int end;

  const SurahTestPart(this.surah, this.start, this.end);

  /// `36:1-60`.
  factory SurahTestPart.parse(String ref) {
    final numbers = ref.split(RegExp('[:-]')).map(int.parse).toList();
    return SurahTestPart(numbers[0], numbers[1], numbers[2]);
  }

  String get ref => '$surah:$start-$end';

  bool contains(int ayah) => ayah >= start && ayah <= end;

  @override
  List<Object?> get props => [surah, start, end];
}

/// How a surah is cut into tests, and which verses each asks.
class SurahTestPlan {
  final SurahTestRules rules;

  const SurahTestPlan(this.rules);

  /// A last part under this many verses joins the one before.
  static const int minLastPart = 12;

  List<SurahTestPart> parts(int surah, int verseCount) {
    if (verseCount <= rules.partVerses) {
      return [SurahTestPart(surah, 1, verseCount)];
    }
    final parts = [
      for (var start = 1; start <= verseCount; start += rules.partVerses)
        SurahTestPart(
          surah,
          start,
          min(start + rules.partVerses - 1, verseCount),
        ),
    ];
    if (parts.length > 1 &&
        parts.last.end - parts.last.start + 1 < minLastPart) {
      final last = parts.removeLast();
      final before = parts.removeLast();
      parts.add(SurahTestPart(surah, before.start, last.end));
    }
    return parts;
  }

  /// The verses of [part] that have a question. Some have none on purpose:
  /// two words long, or nearly the same as another verse.
  Set<int> playable(SurahTestPart part, EpreuveCatalog catalog) => {
    for (final question in catalog.ofSurah(part.surah))
      if (part.contains(question.ayah)) question.ayah,
  };

  int questionCount(SurahTestPart part, int verseCount, int playable) =>
      verseCount <= rules.allUpToVerses
      ? playable
      : min(rules.questionCount, playable);

  /// Draws a test: never two questions on the same verse, both formats in
  /// about equal shares. Verses not asked in [previous] (verse: format)
  /// come first; one asked again takes its other format.
  List<EpreuveReviewQuestion> draw(
    SurahTestPart part,
    int verseCount,
    EpreuveCatalog catalog,
    Random random, {
    Map<int, String> previous = const {},
  }) {
    final byVerse = <int, Map<String, EpreuveReviewQuestion>>{};
    for (final question in catalog.ofSurah(part.surah)) {
      if (part.contains(question.ayah)) {
        (byVerse[question.ayah] ??= {})[question.format] = question;
      }
    }
    final fresh = [
      for (final ayah in byVerse.keys)
        if (!previous.containsKey(ayah)) ayah,
    ]..shuffle(random);
    final again = [
      for (final ayah in byVerse.keys)
        if (previous.containsKey(ayah)) ayah,
    ]..shuffle(random);
    final verses = [
      ...fresh,
      ...again,
    ].take(questionCount(part, verseCount, byVerse.length)).toList();

    final drawn = <EpreuveReviewQuestion>[];
    var formatA = 0;
    EpreuveReviewQuestion pick(int ayah, String wanted) {
      final question = byVerse[ayah]![wanted] ?? byVerse[ayah]!.values.first;
      if (question.format == 'A') formatA++;
      return question;
    }

    // The verses asked again first: their format is not free.
    for (final ayah in verses.where(previous.containsKey)) {
      drawn.add(pick(ayah, previous[ayah] == 'A' ? 'B' : 'A'));
    }
    final target = verses.length.isEven
        ? verses.length ~/ 2
        : verses.length ~/ 2 + random.nextInt(2);
    for (final ayah in verses.where((v) => !previous.containsKey(v))) {
      drawn.add(pick(ayah, formatA < target ? 'A' : 'B'));
    }
    return drawn..shuffle(random);
  }
}
