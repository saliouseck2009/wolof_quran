import 'dart:math';

import 'package:equatable/equatable.dart';
// The list behind getVerse, which scans it at each call.
import 'package:quran/quran_text.dart' show quranText;

import '../../../core/reading/local_date.dart';
import 'memorisation.dart' show MemoCatalog;
import 'quiz_rules.dart';

/// How the meaning of the verses is learned: from a translation to read, or
/// by ear, from the one the imam gives in Wolof after each verse.
enum MasteryWay {
  reading('verset'),
  listening('oreille');

  /// What the keys and the games of this way start with (`verset:67:3`).
  final String kind;

  const MasteryWay(this.kind);

  /// The way of a key or of the ref of a game (`oreille:67:1-7`).
  static MasteryWay of(String ref) => values.firstWhere(
    (way) => ref.startsWith('${way.kind}:'),
    orElse: () => throw FormatException('Not about a verse', ref),
  );
}

/// The two ways a thing is asked, in the order they are asked.
enum MasteryDirection {
  /// The Arabic verse is shown and its translation is to find, or the name
  /// of a surah and its number. By ear, the translation is heard and its
  /// verse is to find.
  forward('A'),

  /// The other way round.
  backward('B');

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

/// One question to ask: the verse, or the surah whose number is learned,
/// and the way it is asked.
typedef MasteryAsk = ({int id, MasteryDirection direction});

/// What an answer does to what the player knows.
enum MasteryStage { practice, confirmation, upkeep }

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
  final String translation;
  final Set<String> arabicWords;
  final Set<String> translationWords;

  /// Words of the Arabic text.
  final int length;

  const _Verse({
    required this.arabic,
    required this.translation,
    required this.arabicWords,
    required this.translationWords,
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
  /// The meaning of every verse in the language of the player, by
  /// reference (`67:3`).
  final Map<String, String> translation;

  /// Verses made of letters only (`2:1`): shown, never asked.
  final Set<String> isolatedLetters;

  MasteryCatalog({required this.translation, required this.isolatedLetters});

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
      final words = [
        for (final word
            in (translation['$surah:${i + 1}'] ?? '').toLowerCase().split(
              _notAWord,
            ))
          if (word.isNotEmpty) word,
      ];
      verses.add(
        _Verse(
          arabic: arabic,
          translation: words.join(' '),
          arabicWords: arabicWords.toSet(),
          translationWords: words.toSet(),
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

  /// The Arabic text of [ref] (`67:3`).
  static String arabicOf(String ref) {
    final [surah, ayah] = ref.split(':').map(int.parse).toList();
    return _arabic[surah]![ayah - 1];
  }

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
        first.translation == second.translation ||
        _mostlyShared(first.arabicWords, second.arabicWords) ||
        _mostlyShared(first.translationWords, second.translationWords);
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
  bool hasMedal(int surah, Map<int, MasteryState> states) => catalog
      .versesOf(surah)
      .every((ayah) => states[ayah]?.isConfirmed ?? false);
}

/// Where the player is with one verse, or the number of one surah. It is
/// learned after a right answer each way, one after the other, then
/// confirmed on a later day, then checked a few times over the months.
class MasteryState extends Equatable {
  /// Right answers since the last mistake, each in its direction.
  final int rightInRow;
  final LocalDate? learnedOn;
  final LocalDate? confirmedOn;

  /// Mistakes, whenever they were made.
  final int lapses;

  /// The check to come once confirmed, from 0; [missedCheck] after a
  /// mistake in one.
  final int checkStep;

  /// The day of that check, null once they are all passed.
  final LocalDate? checkOn;

  static const int missedCheck = -1;

  const MasteryState({
    this.rightInRow = 0,
    this.learnedOn,
    this.confirmedOn,
    this.lapses = 0,
    this.checkStep = 0,
    this.checkOn,
  });

  bool get isLearned => learnedOn != null;

  bool get isConfirmed => confirmedOn != null;

  /// Learned on a day before [today] and not confirmed yet.
  bool canConfirm(LocalDate today) =>
      !isConfirmed && (learnedOn?.isBefore(today) ?? false);

  /// Confirmed once, then missed in a check: to look at again. What was
  /// earned with it stays earned.
  bool get needsRefresh => isConfirmed && checkStep == missedCheck;

  bool canCheck(LocalDate today) =>
      isConfirmed && checkOn != null && !checkOn!.isAfter(today);

  /// The way it is asked next while it is learned.
  MasteryDirection get nextDirection =>
      MasteryDirection.values[rightInRow % MasteryDirection.values.length];

  MasteryState get _missed => MasteryState(lapses: lapses + 1);

  /// After an answer. An answer that does not apply (the clock of the
  /// phone was set back, say) changes nothing.
  MasteryState answered(
    MasteryStage stage, {
    required MasteryDirection direction,
    required bool right,
    required LocalDate today,
    required List<int> checkDays,
  }) => switch (stage) {
    MasteryStage.practice => _practised(direction, right, today),
    MasteryStage.confirmation => _confirmed(right, today, checkDays),
    MasteryStage.upkeep => _checked(right, today, checkDays),
  };

  /// Once learned, only the confirmation counts.
  MasteryState _practised(
    MasteryDirection direction,
    bool right,
    LocalDate today,
  ) {
    if (isLearned) return this;
    if (!right) return _missed;
    if (direction != nextDirection) return this;
    final count = rightInRow + 1;
    return MasteryState(
      rightInRow: count,
      learnedOn: count == MasteryDirection.values.length ? today : null,
      lapses: lapses,
    );
  }

  /// Confirmed, or sent back to learn.
  MasteryState _confirmed(bool right, LocalDate today, List<int> checkDays) {
    if (!canConfirm(today)) return this;
    if (!right) return _missed;
    return MasteryState(
      rightInRow: rightInRow,
      learnedOn: learnedOn,
      confirmedOn: today,
      lapses: lapses,
      checkOn: checkDays.isEmpty ? null : today.addDays(checkDays.first),
    );
  }

  /// The next check, or the same tomorrow after a mistake, and then the
  /// first one again.
  MasteryState _checked(bool right, LocalDate today, List<int> checkDays) {
    if (!canCheck(today)) return this;
    final step = right ? checkStep + 1 : missedCheck;
    return MasteryState(
      rightInRow: rightInRow,
      learnedOn: learnedOn,
      confirmedOn: confirmedOn,
      lapses: right ? lapses : lapses + 1,
      checkStep: step,
      checkOn: !right
          ? today.addDays(1)
          : step < checkDays.length
          ? today.addDays(checkDays[step])
          : null,
    );
  }

  @override
  List<Object?> get props => [
    rightInRow,
    learnedOn,
    confirmedOn,
    lapses,
    checkStep,
    checkOn,
  ];
}

/// What a game asks, in order. The things to know are verses of a surah,
/// or surahs for their numbers.
class MasterySeries {
  const MasterySeries._();

  /// Those of [ids] still to learn, shuffled. [followUp] says what each
  /// answer adds at the end.
  static List<MasteryAsk> practice(
    Iterable<int> ids,
    Map<int, MasteryState> states,
    Random random,
  ) => [
    for (final id in ids)
      if (!(states[id]?.isLearned ?? false))
        (id: id, direction: (states[id] ?? const MasteryState()).nextDirection),
  ]..shuffle(random);

  /// Asked later in the same exercise, until it is learned.
  static MasteryAsk? followUp(int id, MasteryState state) =>
      state.isLearned ? null : (id: id, direction: state.nextDirection);

  /// What is to confirm on [today], shuffled, [max] at most.
  static List<MasteryAsk> confirmation(
    Map<int, MasteryState> states,
    LocalDate today,
    Random random, {
    int? max,
  }) => _asks(
    [
      for (final MapEntry(key: id, value: state) in states.entries)
        if (state.canConfirm(today)) id,
    ]..shuffle(random),
    max,
  );

  /// What is to check on [today], the [max] waiting for the longest time,
  /// shuffled.
  static List<MasteryAsk> upkeep(
    Map<int, MasteryState> states,
    LocalDate today,
    Random random, {
    int? max,
  }) {
    final due = [
      for (final MapEntry(key: id, value: state) in states.entries)
        if (state.canCheck(today)) id,
    ]..shuffle(random);
    due.sort((a, b) => states[a]!.checkOn!.compareTo(states[b]!.checkOn!));
    return _asks(due, max)..shuffle(random);
  }

  static List<MasteryAsk> _asks(List<int> ids, int? max) => [
    for (final id in ids.take(max ?? ids.length))
      (id: id, direction: MasteryDirection.forward),
  ];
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

  /// Translations to hear in one question: each one takes time.
  static const int _heardChoices = 3;

  /// [heard]: the choices are heard. They then all come from the surah, the
  /// only one whose audio is needed.
  MasteryQuestion question(
    MasteryStep step,
    int ayah,
    MasteryDirection direction,
    Random random, {
    bool heard = false,
  }) {
    final surah = step.surah;
    final right = '$surah:$ayah';
    final length = catalog.wordsOf(surah, ayah);
    final wanted =
        (heard
            ? _heardChoices
            : length > rules.longVerseWords
            ? rules.longChoices
            : rules.choices) -
        1;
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
      !heard && wrong.length < wanted && away < MasteryCatalog.surahCount;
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
