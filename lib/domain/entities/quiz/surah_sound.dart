import 'package:equatable/equatable.dart';

/// A verse said by the imam.
class VerseSound extends Equatable {
  /// The verse in Arabic, then its translation in Wolof. Null for someone who
  /// only has the translation.
  final String? whole;

  /// The translation alone.
  final String wolof;

  const VerseSound({required this.whole, required this.wolof});

  @override
  List<Object?> get props => [whole, wolof];
}

/// The audio of a surah, needed to learn it by ear.
sealed class SurahSound extends Equatable {
  const SurahSound();

  @override
  List<Object?> get props => const [];
}

/// Every verse can be played, whole or in Wolof only.
class SurahSoundReady extends SurahSound {
  /// By number.
  final Map<int, VerseSound> verses;

  const SurahSoundReady(this.verses);

  @override
  List<Object?> get props => [verses];
}

/// To download first.
class SurahSoundMissing extends SurahSound {
  /// Its files are on the phone, but they are not those whose Wolof was
  /// found: they were corrected since, or one is damaged.
  final bool outdated;

  const SurahSoundMissing({required this.outdated});

  @override
  List<Object?> get props => [outdated];
}

class SurahSoundLoading extends SurahSound {
  /// From 0 to 1.
  final double progress;

  const SurahSoundLoading(this.progress);

  @override
  List<Object?> get props => [progress];
}

/// The download failed.
class SurahSoundFailed extends SurahSound {
  const SurahSoundFailed();
}

/// The files are there, but those in Wolof only could not be written.
class SurahSoundUnprepared extends SurahSound {
  const SurahSoundUnprepared();
}
