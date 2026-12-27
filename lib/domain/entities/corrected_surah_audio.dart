import 'package:equatable/equatable.dart';

/// A surah whose audio archive was corrected online after people had
/// downloaded it. One verse is enough to tell the two versions apart: its
/// file has another size in every older archive.
class CorrectedSurahAudio extends Equatable {
  final int surahNumber;

  /// The verse whose file tells the versions apart.
  final int markerAyah;

  /// Sizes in bytes of the file of [markerAyah] in the older archives.
  final Set<int> oldSizes;

  /// Size of the archive to download, in millions of bytes.
  final int megabytes;

  /// The archives to download again, when the catalogue tells the versions:
  /// the recitation, its Wolof, or both. Empty for Imam Sarr.
  final Map<String, int> versions;

  const CorrectedSurahAudio({
    required this.surahNumber,
    this.markerAyah = 0,
    this.oldSizes = const {},
    required this.megabytes,
    this.versions = const {},
  });

  @override
  List<Object?> get props => [
    surahNumber,
    markerAyah,
    oldSizes,
    megabytes,
    versions,
  ];
}
