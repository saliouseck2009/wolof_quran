/// A surah that plays while its verses are still coming, one file per verse.
///
/// Tracks are counted from 0 in the whole surah. The phone's player only holds
/// those from [windowStart] to [windowEnd], without a gap: a verse that comes
/// early waits for the ones before it.
class ArrivingSurah {
  ArrivingSurah({
    required this.ticket,
    required this.ayahs,
    required Iterable<int> ready,
    required int start,
    required this.onNeeded,
  }) : _wanted = start,
       windowStart = start,
       windowEnd = start {
    for (final ayah in ready) {
      markReady(ayah);
    }
  }

  /// The playback these verses belong to. A verse asked for by a former one is
  /// ignored.
  final int ticket;

  /// The verse of each track, 0 for the introduction.
  final List<int> ayahs;

  /// Told which verse the player waits for: it goes before the others.
  final void Function(int ayah) onNeeded;

  final _ready = <int>{};
  int windowStart;
  int windowEnd;

  /// Whether the sound goes on once the verse is there: the last thing the
  /// person asked for.
  bool playWhenReady = true;

  /// The track, in the phone's player, that ended while the next was missing.
  /// Its end is already told: adding the next verse makes some phones report
  /// it again.
  int? endedAt;

  int? _wanted;
  Duration _offset = Duration.zero;

  /// Changes at each [goTo], so that a slow load sees it was replaced.
  int moves = 0;

  /// One change of the phone's player at a time.
  bool isSettling = false;

  /// The track the player waits for, or null while a verse is heard.
  int? get wanted => _wanted;
  Duration get offset => _offset;
  bool get isWaiting => _wanted != null;

  /// Whether the player holds the surah up to its last verse.
  bool get reachesEnd => windowEnd == ayahs.length;
  bool get isComplete => _ready.length == ayahs.length;

  /// The track of a verse that was not there yet, or null.
  int? markReady(int ayah) {
    final track = ayahs.indexOf(ayah);
    return track >= 0 && _ready.add(track) ? track : null;
  }

  bool isReady(int track) => _ready.contains(track);

  bool holds(int track) => track >= windowStart && track < windowEnd;

  void goTo(int track, [Duration offset = Duration.zero]) {
    _wanted = track;
    _offset = offset;
    moves++;
  }

  void arrived() {
    _wanted = null;
    _offset = Duration.zero;
  }

  /// The end of the verses that are there without a gap from [track].
  int runFrom(int track) {
    var end = track;
    while (_ready.contains(end)) {
      end++;
    }
    return end;
  }

  /// How many verses the player keeps ahead. Adding them a few at a time,
  /// rather than one by one, disturbs it less often.
  static const int _ahead = 5;

  /// Whether to hand over the next verses while [current] is heard.
  bool shouldAppend(int current) {
    if (reachesEnd || !isReady(windowEnd)) return false;
    return _wanted == windowEnd ||
        windowEnd - current <= _ahead ||
        runFrom(windowEnd) == ayahs.length;
  }
}
