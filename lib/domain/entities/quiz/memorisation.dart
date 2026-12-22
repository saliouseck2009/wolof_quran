import 'dart:math';

import 'package:equatable/equatable.dart';
// The list behind getVerse, which scans it at each call.
import 'package:quran/quran_text.dart' show quranText;

/// A verse in the index of the `memorisation` pack.
class MemoVerse extends Equatable {
  final int surah;
  final int ayah;
  final int juz;
  final int hizb;
  final int quarter;

  /// Verses that look like it (`31:5`).
  final List<String> similar;

  /// The same text opens or fills a verse of another place.
  final bool identicalElsewhere;

  /// « الم » and the like.
  final bool isolatedLetters;

  const MemoVerse({
    required this.surah,
    required this.ayah,
    required this.juz,
    required this.hizb,
    required this.quarter,
    this.similar = const [],
    this.identicalElsewhere = false,
    this.isolatedLetters = false,
  });

  String get ref => '$surah:$ayah';

  @override
  List<Object?> get props => [surah, ayah];
}

/// The five tabs of FunMemoZone.
enum MemoZoneKind {
  surah('sourate', 114),
  juz('juz', 30),
  hizb('hizb', 60),
  quarter('quart', 240),
  all('tout', 0);

  final String id;

  /// How many there are to choose from.
  final int count;

  const MemoZoneKind(this.id, this.count);

  /// Number of the zone of this kind [verse] is in.
  int numberOf(MemoVerse verse) => switch (this) {
    MemoZoneKind.surah => verse.surah,
    MemoZoneKind.juz => verse.juz,
    MemoZoneKind.hizb => verse.hizb,
    MemoZoneKind.quarter => verse.quarter,
    MemoZoneKind.all => 0,
  };
}

/// What the player wants to be tested on: one or several surahs, juz, hizb
/// or quarters, or the whole Quran.
class MemoZone extends Equatable {
  final MemoZoneKind kind;

  /// Ascending; empty for the whole Quran.
  final List<int> numbers;

  const MemoZone(this.kind, this.numbers);

  factory MemoZone.of(MemoZoneKind kind, Iterable<int> numbers) =>
      MemoZone(kind, numbers.toSet().toList()..sort());

  /// `juz:30`, `sourate:78,80`, `tout`.
  factory MemoZone.parse(String ref) {
    final parts = ref.split(':');
    final kind = MemoZoneKind.values.firstWhere((k) => k.id == parts.first);
    return MemoZone(kind, [
      if (parts.length > 1) ...parts[1].split(',').map(int.parse),
    ]);
  }

  String get ref =>
      numbers.isEmpty ? kind.id : '${kind.id}:${numbers.join(',')}';

  bool contains(MemoVerse verse) =>
      kind == MemoZoneKind.all || numbers.contains(kind.numberOf(verse));

  @override
  List<Object?> get props => [kind, numbers];
}

/// The two questions of the game.
enum MemoFormat {
  /// « De quelle sourate vient ce verset ? »
  surah('sourate'),

  /// « Quel verset vient après ? »
  next('suite');

  final String id;

  const MemoFormat(this.id);

  static MemoFormat? fromId(String id) {
    for (final format in values) {
      if (format.id == id) return format;
    }
    return null;
  }
}

/// What must be shown for a single verse to be able to follow.
enum MemoNextCue {
  /// The verse is enough.
  alone,

  /// A refrain: the verse before it is shown too.
  withPrevious,

  /// Not asked: the end of a surah, or several sequels whatever is shown.
  none,
}

/// The index of the Quran and what its text allows to ask. Building it
/// reads every verse: done once, away from the screens.
class MemoCatalog {
  final String contentVersion;

  /// The 6 236 verses in order.
  final List<MemoVerse> verses;

  final List<String> _texts;
  final Map<String, int> _index;
  final List<bool> _surahAllowed;
  final List<MemoNextCue> _cues;
  final Map<String, List<int>> _byFirstWord;
  final Map<String, List<int>> _byFirstWords;

  const MemoCatalog._(
    this.contentVersion,
    this.verses,
    this._texts,
    this._index,
    this._surahAllowed,
    this._cues,
    this._byFirstWord,
    this._byFirstWords,
  );

  factory MemoCatalog(String contentVersion, List<MemoVerse> verses) {
    final contents = {
      for (final row in quranText.cast<Map>())
        '${row['surah_number']}:${row['verse_number']}': '${row['content']}',
    };
    final texts = [for (final verse in verses) fold(contents[verse.ref] ?? '')];
    final index = {for (final (i, verse) in verses.indexed) verse.ref: i};

    final homes = <String, Set<int>>{};
    final sequels = <String, Set<String>>{};
    final sequelsAfterPrevious = <String, Set<String>>{};
    bool isLast(int i) =>
        i + 1 >= verses.length || verses[i + 1].surah != verses[i].surah;
    String pair(int i) => '${texts[i - 1]}|${texts[i]}';
    for (var i = 0; i < verses.length; i++) {
      (homes[texts[i]] ??= {}).add(verses[i].surah);
      if (isLast(i)) continue;
      (sequels[texts[i]] ??= {}).add(texts[i + 1]);
      if (verses[i].ayah > 1) {
        (sequelsAfterPrevious[pair(i)] ??= {}).add(texts[i + 1]);
      }
    }

    final byFirstWord = <String, List<int>>{};
    final byFirstWords = <String, List<int>>{};
    for (var i = 0; i < verses.length; i++) {
      final words = texts[i].split(' ');
      (byFirstWord[words.first] ??= []).add(i);
      if (words.length > 1) {
        (byFirstWords['${words[0]} ${words[1]}'] ??= []).add(i);
      }
    }
    return MemoCatalog._(
      contentVersion,
      verses,
      texts,
      index,
      [
        for (var i = 0; i < verses.length; i++)
          !verses[i].identicalElsewhere &&
              !verses[i].isolatedLetters &&
              homes[texts[i]]!.length == 1,
      ],
      [
        for (var i = 0; i < verses.length; i++)
          isLast(i)
              ? MemoNextCue.none
              : sequels[texts[i]]!.length == 1
              ? MemoNextCue.alone
              : verses[i].ayah > 1 && sequelsAfterPrevious[pair(i)]!.length == 1
              ? MemoNextCue.withPrevious
              : MemoNextCue.none,
      ],
      byFirstWord,
      byFirstWords,
    );
  }

  static final _marks = RegExp(
    '[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]',
  );
  static final _alefs = RegExp('[\u0622\u0623\u0625\u0671]');
  static final _spaces = RegExp(r'\s+');

  /// The letters of a verse: two texts that differ only by a vowel or a
  /// pause mark look the same to a player.
  static String fold(String verse) => verse
      .replaceAll(_marks, '')
      .replaceAll(_alefs, '\u0627')
      .replaceAll(_spaces, ' ')
      .trim();

  int? indexOf(String ref) => _index[ref];

  bool canAskSurah(int i) => _surahAllowed[i];

  MemoNextCue nextCue(int i) => _cues[i];

  bool sameText(int a, int b) => _texts[a] == _texts[b];

  int lengthOf(int i) => _texts[i].length;

  List<int> similarTo(int i) => [
    for (final ref in verses[i].similar) ?_index[ref],
  ];

  /// Verses with the same first two words as [i], itself included.
  List<int> sameStart(int i) {
    final words = _texts[i].split(' ');
    return words.length < 2
        ? const []
        : _byFirstWords['${words[0]} ${words[1]}'] ?? const [];
  }

  List<int> sameFirstWord(int i) =>
      _byFirstWord[_texts[i].split(' ').first] ?? const [];

  /// Two verses easy to take for each other.
  bool lookAlike(int a, int b) {
    if (similarTo(a).contains(b) || similarTo(b).contains(a)) return true;
    if (sameStart(a).contains(b)) return true;
    final wordsA = _texts[a].split(' ').toSet();
    final wordsB = _texts[b].split(' ').toSet();
    return wordsA.intersection(wordsB).length * 2 >=
        wordsA.union(wordsB).length;
  }

  MemoZoneSummary summary(MemoZone zone) {
    final surahs = <int>{};
    var count = 0;
    for (final verse in verses) {
      if (!zone.contains(verse)) continue;
      surahs.add(verse.surah);
      count++;
    }
    return MemoZoneSummary(surahs: surahs.length, verses: count);
  }
}

/// « Juz 30 · 37 sourates · 564 versets ».
class MemoZoneSummary extends Equatable {
  final int surahs;
  final int verses;

  const MemoZoneSummary({required this.surahs, required this.verses});

  @override
  List<Object?> get props => [surahs, verses];
}

/// A question made from the index. No pack holds it: its id carries its
/// choices, so a revision can ask it again as it was.
class MemoQuestion extends Equatable {
  /// The verse shown, in [MemoCatalog.verses].
  final int index;
  final MemoFormat format;

  /// The choices, the right one first: surah numbers, or `81:2`.
  final List<String> refs;

  /// The verse before is shown too.
  final bool withPrevious;

  const MemoQuestion({
    required this.index,
    required this.format,
    required this.refs,
    this.withPrevious = false,
  });

  @override
  List<Object?> get props => [index, format, refs, withPrevious];
}

/// Draws the questions of a zone. Pure: the same [Random] gives the same
/// series.
class MemoGenerator {
  final MemoCatalog catalog;

  const MemoGenerator(this.catalog);

  /// Under this many questions, a wider zone is offered.
  static const int smallZone = 5;

  Set<int> _surahs(MemoZone zone) => {
    for (final verse in catalog.verses)
      if (zone.contains(verse)) verse.surah,
  };

  /// The next verse must be in the zone too: the player did not say they
  /// know what comes after it.
  bool _canAskNext(int i, MemoZone zone) =>
      catalog.nextCue(i) != MemoNextCue.none &&
      zone.contains(catalog.verses[i + 1]);

  /// Verses of [zone] with at least one question.
  List<int> playable(MemoZone zone) {
    final severalSurahs = _surahs(zone).length > 1;
    return [
      for (final (i, verse) in catalog.verses.indexed)
        if (zone.contains(verse) &&
            ((severalSurahs && catalog.canAskSurah(i)) || _canAskNext(i, zone)))
          i,
    ];
  }

  /// At most [count] questions, a verse asked once. The verses in [avoid]
  /// (`67:3`) come last.
  List<MemoQuestion> draw(
    MemoZone zone,
    int count,
    Random random, {
    bool traps = false,
    Set<String> avoid = const {},
  }) {
    final verses = playable(zone)..shuffle(random);
    bool seen(int i) => avoid.contains(catalog.verses[i].ref);
    final drawn = [
      ...verses.where((i) => !seen(i)),
      ...verses.where(seen),
    ].take(count).toList();

    final surahs = _surahs(zone);
    bool surah(int i) => surahs.length > 1 && catalog.canAskSurah(i);
    bool next(int i) => _canAskNext(i, zone);
    // The verses with a single format first, then the others even it out.
    final formats = <int, MemoFormat>{
      for (final i in drawn)
        if (!surah(i))
          i: MemoFormat.next
        else if (!next(i))
          i: MemoFormat.surah,
    };
    var balance = 0;
    for (final format in formats.values) {
      balance += format == MemoFormat.surah ? 1 : -1;
    }
    for (final i in drawn) {
      formats.putIfAbsent(i, () {
        final asksSurah = balance < 0 || (balance == 0 && random.nextBool());
        balance += asksSurah ? 1 : -1;
        return asksSurah ? MemoFormat.surah : MemoFormat.next;
      });
    }
    return [
      for (final i in drawn)
        formats[i] == MemoFormat.surah
            ? surahQuestion(i, zone, random, traps: traps)
            : nextQuestion(i, zone, random, traps: traps),
    ];
  }

  MemoQuestion surahQuestion(
    int i,
    MemoZone zone,
    Random random, {
    bool traps = false,
  }) {
    final right = catalog.verses[i].surah;
    final wrong = <int>{};
    void add(Iterable<int> surahs) {
      for (final surah in surahs) {
        if (wrong.length == 2) return;
        if (surah != right) wrong.add(surah);
      }
    }

    if (traps) {
      for (final group in [catalog.similarTo(i), catalog.sameStart(i)]) {
        add(
          [for (final other in group) catalog.verses[other].surah]
            ..shuffle(random),
        );
      }
    }
    final surahs = _surahs(zone);
    add(surahs.toList()..shuffle(random));
    // A zone of two surahs: the third one is next to them.
    for (var step = 1; wrong.length < 2; step++) {
      add([
        for (final surah in [
          surahs.reduce(max) + step,
          surahs.reduce(min) - step,
        ]..shuffle(random))
          if (surah >= 1 && surah <= 114) surah,
      ]);
    }
    return MemoQuestion(
      index: i,
      format: MemoFormat.surah,
      refs: ['$right', for (final surah in wrong) '$surah'],
    );
  }

  MemoQuestion nextQuestion(
    int i,
    MemoZone zone,
    Random random, {
    bool traps = false,
  }) {
    final right = i + 1;
    final withPrevious = catalog.nextCue(i) == MemoNextCue.withPrevious;
    final wrong = <int>[];
    bool fits(int other) =>
        !catalog.sameText(other, i) &&
        !(withPrevious && catalog.sameText(other, i - 1)) &&
        !catalog.sameText(other, right) &&
        !wrong.any((w) => catalog.sameText(other, w));
    int gap(int other) =>
        (catalog.lengthOf(other) - catalog.lengthOf(right)).abs();

    /// Two at random among the closest in length.
    void add(Iterable<int> candidates, {int closest = 8}) {
      if (wrong.length == 2) return;
      final sorted = candidates.where(fits).toList()
        ..shuffle(random)
        ..sort((a, b) => gap(a).compareTo(gap(b)));
      for (final other in sorted.take(closest).toList()..shuffle(random)) {
        if (wrong.length == 2) return;
        if (fits(other)) wrong.add(other);
      }
      // Eight verses of the same text leave the choice short.
      for (final other in sorted.skip(closest)) {
        if (wrong.length == 2) return;
        if (fits(other)) wrong.add(other);
      }
    }

    if (traps) {
      add(catalog.similarTo(right));
      add([
        for (final other in catalog.similarTo(i))
          if (other + 1 < catalog.verses.length) other + 1,
      ]);
      add(catalog.sameStart(right), closest: 4);
      final limit = max(12, catalog.lengthOf(right) ~/ 2);
      add(catalog.sameFirstWord(right).where((other) => gap(other) <= limit));
    }
    add([
      for (final (other, verse) in catalog.verses.indexed)
        if (zone.contains(verse)) other,
    ]);
    // A very small zone: the verses around it.
    for (var reach = 10; wrong.length < 2; reach *= 2) {
      add([
        for (
          var other = max(0, i - reach);
          other <= min(catalog.verses.length - 1, i + reach);
          other++
        )
          other,
      ]);
    }
    return MemoQuestion(
      index: i,
      format: MemoFormat.next,
      refs: [
        catalog.verses[right].ref,
        for (final other in wrong) catalog.verses[other].ref,
      ],
      withPrevious: withPrevious,
    );
  }

  /// Wider zones to offer in place of a small one: the surahs next to it,
  /// then the juz it is in.
  List<MemoZone> widen(MemoZone zone) {
    final juz = {
      for (final verse in catalog.verses)
        if (zone.contains(verse)) verse.juz,
    };
    return [
      if (zone.kind == MemoZoneKind.surah && zone.numbers.isNotEmpty)
        MemoZone.of(MemoZoneKind.surah, [
          max(1, zone.numbers.first - 1),
          ...zone.numbers,
          min(114, zone.numbers.last + 1),
        ]),
      if (zone.kind != MemoZoneKind.juz && zone.kind != MemoZoneKind.all)
        MemoZone.of(MemoZoneKind.juz, juz),
    ];
  }
}

/// « Réussite aux exercices »: the verses of a zone found the last time
/// they were asked (gap 14 of the design file), and how many were asked.
class MemoSuccess extends Equatable {
  final int right;
  final int seen;

  const MemoSuccess({required this.right, required this.seen});

  /// From the last answer to each verse (`67:3`: right).
  factory MemoSuccess.of(
    MemoZone zone,
    MemoCatalog catalog,
    Map<String, bool> lastAnswers,
  ) {
    var right = 0;
    var seen = 0;
    for (final MapEntry(key: ref, value: found) in lastAnswers.entries) {
      final i = catalog.indexOf(ref);
      if (i == null || !zone.contains(catalog.verses[i])) continue;
      seen++;
      if (found) right++;
    }
    return MemoSuccess(right: right, seen: seen);
  }

  int get percent => seen == 0 ? 0 : (100 * right / seen).round();

  @override
  List<Object?> get props => [right, seen];
}
