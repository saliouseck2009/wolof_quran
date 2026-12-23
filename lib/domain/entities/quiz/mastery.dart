import 'dart:math';

import 'package:equatable/equatable.dart';
// The list behind getVerse, which scans it at each call.
import 'package:quran/quran_text.dart' show quranText;

import '../../../core/reading/local_date.dart';
import 'memorisation.dart' show MemoCatalog;
import 'quiz_rules.dart';

/// The two ways a verse is asked, in the order they are asked.
enum MasteryDirection {
  /// The Arabic verse is shown, its translation is to find.
  toFrench('A'),

  /// The translation is shown, the Arabic verse is to find.
  toArabic('B');

  /// Same letters as the formats of the `epreuve` pack.
  final String id;

  const MasteryDirection(this.id);

  static MasteryDirection fromId(String id) =>
      values.firstWhere((direction) => direction.id == id);
}

/// A few verses of a surah learned together.
class MasteryStep extends Equatable {
  final int surah;

  /// The verses shown: every verse of the surah is in one step.
  final int start;
  final int end;

  /// The verses asked, ascending: neither the isolated letters nor a text
  /// already met in the surah.
  final List<int> verses;

  const MasteryStep({
    required this.surah,
    required this.start,
    required this.end,
    required this.verses,
  });

  @override
  List<Object?> get props => [surah, start, end, verses];
}

/// One question to ask: the verse and the way it is asked.
typedef MasteryAsk = ({int ayah, MasteryDirection direction});

/// A question made from the texts. No pack holds it.
class MasteryQuestion extends Equatable {
  final int surah;
  final int ayah;
  final MasteryDirection direction;

  /// The verses to choose from (`67:3`), the right one first.
  final List<String> refs;

  const MasteryQuestion({
    required this.surah,
    required this.ayah,
    required this.direction,
    required this.refs,
  });

  @override
  List<Object?> get props => [surah, ayah, direction, refs];
}

/// What a verse says, reduced to what a player can tell apart.
class _Verse {
  final String arabic;
  final String french;
  final Set<String> arabicWords;
  final Set<String> frenchWords;

  /// Words of the Arabic text.
  final int length;

  const _Verse({
    required this.arabic,
    required this.french,
    required this.arabicWords,
    required this.frenchWords,
    required this.length,
  });
}

class _Surah {
  /// By verse number, from 1.
  final List<_Verse> verses;

  /// The verse to know for each verse; null for isolated letters.
  final List<int?> toKnow;

  const _Surah(this.verses, this.toKnow);
}

/// The verses of the Quran and which of them are to know. A surah is read
/// the first time it is needed.
class MasteryCatalog {
  /// The translation of every verse, by reference (`67:3`).
  final Map<String, String> french;

  /// Verses made of letters only (`2:1`): shown, never asked.
  final Set<String> isolatedLetters;

  MasteryCatalog({required this.french, required this.isolatedLetters});

  static const int surahCount = 114;

  static final Map<int, List<String>> _arabic = () {
    final surahs = <int, List<String>>{};
    for (final row in quranText.cast<Map>()) {
      (surahs[row['surah_number'] as int] ??= []).add('${row['content']}');
    }
    return surahs;
  }();

  static final _notAWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  final Map<int, _Surah> _surahs = {};

  _Surah _surah(int surah) => _surahs[surah] ??= () {
    final verses = <_Verse>[];
    for (final (i, text) in _arabic[surah]!.indexed) {
      final arabic = MemoCatalog.fold(text);
      final arabicWords = arabic.split(' ');
      final frenchWords = [
        for (final word
            in (french['$surah:${i + 1}'] ?? '').toLowerCase().split(_notAWord))
          if (word.isNotEmpty) word,
      ];
      verses.add(
        _Verse(
          arabic: arabic,
          french: frenchWords.join(' '),
          arabicWords: arabicWords.toSet(),
          frenchWords: frenchWords.toSet(),
          length: arabicWords.length,
        ),
      );
    }
    final first = <String, int>{};
    return _Surah(verses, [
      for (final (i, verse) in verses.indexed)
        isolatedLetters.contains('$surah:${i + 1}')
            ? null
            : first[verse.arabic] ??= i + 1,
    ]);
  }();

  _Verse _verse(String ref) {
    final separator = ref.indexOf(':');
    return _surah(
      int.parse(ref.substring(0, separator)),
    ).verses[int.parse(ref.substring(separator + 1)) - 1];
  }

  int verseCount(int surah) => _surah(surah).verses.length;

  /// The verse learned for [ayah]: itself, or the first one with the same
  /// text (a refrain). Null for isolated letters.
  int? verseToKnow(int surah, int ayah) => _surah(surah).toKnow[ayah - 1];

  /// The verses to know, ascending.
  List<int> versesOf(int surah) => [
    for (final (i, first) in _surah(surah).toKnow.indexed)
      if (first == i + 1) i + 1,
  ];

  /// Words of the Arabic text.
  int wordsOf(int surah, int ayah) => _surah(surah).verses[ayah - 1].length;

  /// Two verses that must not be offered together: the same text, the same
  /// translation, or nearly.
  bool lookAlike(String a, String b) {
    final first = _verse(a);
    final second = _verse(b);
    return first.arabic == second.arabic ||
        first.french == second.french ||
        _mostlyShared(first.arabicWords, second.arabicWords) ||
        _mostlyShared(first.frenchWords, second.frenchWords);
  }

  static bool _mostlyShared(Set<String> a, Set<String> b) {
    final shared = a.where(b.contains).length;
    return shared * 4 >= (a.length + b.length - shared) * 3;
  }
}

/// How a surah is cut into steps, and when it is known.
class MasteryPlan {
  final MasteryCatalog catalog;
  final MasteryRules rules;

  MasteryPlan(this.catalog, this.rules);

  /// A last step under this many verses joins the one before, which may
  /// then hold [_joined] more than the others.
  static const int _minLastStep = 3;
  static const int _joined = _minLastStep - 1;

  final Map<int, List<MasteryStep>> _steps = {};

  List<MasteryStep> stepsOf(int surah) => _steps[surah] ??= () {
    final groups = <List<int>>[];
    var words = 0;
    for (final ayah in catalog.versesOf(surah)) {
      final length = catalog.wordsOf(surah, ayah);
      if (groups.isEmpty ||
          groups.last.length >= rules.stepVerses ||
          words + length > rules.stepWords) {
        groups.add([]);
        words = 0;
      }
      groups.last.add(ayah);
      words += length;
    }
    if (groups.length > 1 &&
        groups.last.length < _minLastStep &&
        groups[groups.length - 2].length + groups.last.length <=
            rules.stepVerses + _joined) {
      final last = groups.removeLast();
      groups.last.addAll(last);
    }
    return [
      for (final (i, verses) in groups.indexed)
        MasteryStep(
          surah: surah,
          start: i == 0 ? 1 : verses.first,
          end: i + 1 == groups.length
              ? catalog.verseCount(surah)
              : groups[i + 1].first - 1,
          verses: List.unmodifiable(verses),
        ),
    ];
  }();

  /// Questions for a player who makes no mistake: each verse both ways,
  /// then once more to confirm it.
  int questionCount(int surah) =>
      catalog.versesOf(surah).length * (MasteryDirection.values.length + 1);

  /// The medal: every verse to know is confirmed, without exception.
  bool hasMedal(int surah, Map<int, VerseMastery> states) => catalog
      .versesOf(surah)
      .every((ayah) => states[ayah]?.isConfirmed ?? false);
}

/// Where the player is with one verse. A verse is learned after a right
/// answer each way, one after the other, then confirmed on a later day.
class VerseMastery extends Equatable {
  /// Right answers since the last mistake, each in its direction.
  final int rightInRow;
  final LocalDate? learnedOn;
  final LocalDate? confirmedOn;

  /// Mistakes on this verse, whenever they were made.
  final int lapses;

  const VerseMastery({
    this.rightInRow = 0,
    this.learnedOn,
    this.confirmedOn,
    this.lapses = 0,
  });

  bool get isLearned => learnedOn != null;

  bool get isConfirmed => confirmedOn != null;

  /// Learned on a day before [today] and not confirmed yet.
  bool canConfirm(LocalDate today) =>
      !isConfirmed && (learnedOn?.isBefore(today) ?? false);

  /// The way the verse is asked next while it is learned.
  MasteryDirection get nextDirection =>
      MasteryDirection.values[rightInRow % MasteryDirection.values.length];

  VerseMastery get _missed => VerseMastery(lapses: lapses + 1);

  /// After an answer in an exercise. A verse already learned does not
  /// change: only its confirmation counts from then on.
  VerseMastery practised(
    MasteryDirection direction, {
    required bool right,
    required LocalDate today,
  }) {
    if (isLearned) return this;
    if (!right) return _missed;
    if (direction != nextDirection) return this;
    final count = rightInRow + 1;
    return VerseMastery(
      rightInRow: count,
      learnedOn: count == MasteryDirection.values.length ? today : null,
      lapses: lapses,
    );
  }

  /// After the answer that confirms the verse, or sends it back to learn.
  VerseMastery confirmed({required bool right, required LocalDate today}) {
    if (!canConfirm(today)) {
      throw StateError('Not to confirm on $today: $this');
    }
    if (!right) return _missed;
    return VerseMastery(
      rightInRow: rightInRow,
      learnedOn: learnedOn,
      confirmedOn: today,
      lapses: lapses,
    );
  }

  @override
  List<Object?> get props => [rightInRow, learnedOn, confirmedOn, lapses];
}

/// What an exercise and a confirmation ask, in order.
class MasterySeries {
  const MasterySeries._();

  /// The verses of [step] still to learn, shuffled. [followUp] says what
  /// each answer adds at the end.
  static List<MasteryAsk> practice(
    MasteryStep step,
    Map<int, VerseMastery> states,
    Random random,
  ) => [
    for (final ayah in step.verses)
      if (!(states[ayah]?.isLearned ?? false))
        (
          ayah: ayah,
          direction: (states[ayah] ?? const VerseMastery()).nextDirection,
        ),
  ]..shuffle(random);

  /// Asked later in the same exercise, until the verse is learned.
  static MasteryAsk? followUp(int ayah, VerseMastery state) =>
      state.isLearned ? null : (ayah: ayah, direction: state.nextDirection);

  /// Every verse of the surah to confirm on [today], shuffled.
  static List<MasteryAsk> confirmation(
    Map<int, VerseMastery> states,
    LocalDate today,
    Random random,
  ) => [
    for (final MapEntry(key: ayah, value: state) in states.entries)
      if (state.canConfirm(today))
        (ayah: ayah, direction: MasteryDirection.toFrench),
  ]..shuffle(random);
}

/// Makes the questions from the texts. Pure: the same [Random] gives the
/// same choices.
class MasteryGenerator {
  final MasteryCatalog catalog;
  final MasteryRules rules;

  const MasteryGenerator(this.catalog, this.rules);

  /// At most this many wrong answers from the step itself: the others vary
  /// with the rest of the surah.
  static const int _fromStep = 2;

  MasteryQuestion question(
    MasteryStep step,
    int ayah,
    MasteryDirection direction,
    Random random,
  ) {
    final surah = step.surah;
    final right = '$surah:$ayah';
    final length = catalog.wordsOf(surah, ayah);
    final wanted =
        (length > rules.longVerseWords ? rules.longChoices : rules.choices) - 1;
    final wrong = <String>[];

    void add(Iterable<int> verses, {int? of, int? upTo}) {
      for (final verse in verses) {
        if (wrong.length >= (upTo ?? wanted)) return;
        final ref = '${of ?? surah}:$verse';
        if (ref != right &&
            !wrong.contains(ref) &&
            !catalog.lookAlike(ref, right) &&
            !wrong.any((other) => catalog.lookAlike(ref, other))) {
          wrong.add(ref);
        }
      }
    }

    // A verse twice as long as the others would give itself away.
    bool near(int of, int verse) {
      final other = catalog.wordsOf(of, verse);
      return other * 2 <= length * 3 + 2 && length * 2 <= other * 3 + 2;
    }

    final verses = catalog.versesOf(surah)..shuffle(random);
    final close = verses.where((verse) => near(surah, verse)).toList();
    add(close.where(step.verses.contains), upTo: min(_fromStep, wanted));
    add(close);
    int gap(int verse) => (catalog.wordsOf(surah, verse) - length).abs();
    add(verses..sort((a, b) => gap(a).compareTo(gap(b))));

    // A surah of three verses: the last choice comes from its neighbours.
    for (
      var away = 1;
      wrong.length < wanted && away < MasteryCatalog.surahCount;
      away++
    ) {
      for (final other in [surah - away, surah + away]..shuffle(random)) {
        if (other < 1 || other > MasteryCatalog.surahCount) continue;
        final around = catalog.versesOf(other)..shuffle(random);
        add(around.where((verse) => near(other, verse)), of: other);
      }
    }
    return MasteryQuestion(
      surah: surah,
      ayah: ayah,
      direction: direction,
      refs: [right, ...wrong],
    );
  }
}
