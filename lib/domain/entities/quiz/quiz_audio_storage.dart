import 'package:equatable/equatable.dart';

/// A Devine lot of the `audio` pack (`devine-facile`…) as it stands on
/// the phone (FunAudioStockage).
class QuizAudioLot extends Equatable {
  /// Devine level: `facile`, `moyen`, `difficile`.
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
  });

  bool get complete => cachedVerses >= verseCount;

  @override
  List<Object?> get props => [
    level,
    verseCount,
    cachedVerses,
    totalBytes,
    cachedBytes,
    pending,
    waitingWifi,
  ];
}

/// What FunAudioStockage shows: the place used and the Devine lots.
class QuizAudioStorageState extends Equatable {
  final int usedBytes;
  final List<QuizAudioLot> lots;

  const QuizAudioStorageState({required this.usedBytes, required this.lots});

  @override
  List<Object?> get props => [usedBytes, lots];
}
