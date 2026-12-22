import 'package:equatable/equatable.dart';

/// A lot of the `audio` pack (`devine-facile`, `juz-30`…) as it stands on
/// the phone (FunAudioStockage).
class QuizAudioLot extends Equatable {
  /// Devine level (`facile`, `moyen`, `difficile`) or `juz-01` to `juz-30`.
  final String level;
  final int verseCount;
  final int cachedVerses;
  final int totalBytes;
  final int cachedBytes;

  /// Some of its verses are in the download queue.
  final bool pending;

  /// Its queued verses wait for Wi-Fi and the phone has none.
  final bool waitingWifi;

  const QuizAudioLot({
    required this.level,
    required this.verseCount,
    required this.cachedVerses,
    required this.totalBytes,
    required this.cachedBytes,
    this.pending = false,
    this.waitingWifi = false,
    this.requested = false,
  });

  /// Downloaded on purpose: kept when the verses listened to are not.
  final bool requested;

  bool get complete => cachedVerses >= verseCount;

  /// Number of the juz, null for a Devine lot.
  int? get juz => level.startsWith('juz-')
      ? int.parse(level.substring('juz-'.length))
      : null;

  /// About how long the rest takes on Wi-Fi: the queue takes four verses
  /// at a time and pauses in between to spare the servers.
  int get downloadMinutes {
    final seconds =
        (verseCount - cachedVerses) / 4 * 0.9 +
        (totalBytes - cachedBytes) / 1500000;
    return (seconds / 60).ceil().clamp(1, 60);
  }

  @override
  List<Object?> get props => [
    level,
    verseCount,
    cachedVerses,
    totalBytes,
    cachedBytes,
    pending,
    waitingWifi,
    requested,
  ];
}

/// What FunAudioStockage shows: the place used, the Devine lots and the 30
/// juz of the memorisation.
class QuizAudioStorageState extends Equatable {
  final int usedBytes;
  final List<QuizAudioLot> lots;
  final List<QuizAudioLot> juz;

  /// The network of the phone now.
  final bool online;
  final bool wifi;

  const QuizAudioStorageState({
    required this.usedBytes,
    required this.lots,
    this.juz = const [],
    this.online = true,
    this.wifi = true,
  });

  QuizAudioLot? juzLot(int number) {
    for (final lot in juz) {
      if (lot.juz == number) return lot;
    }
    return null;
  }

  @override
  List<Object?> get props => [usedBytes, lots, juz, online, wifi];
}
