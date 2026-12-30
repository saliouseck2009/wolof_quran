import 'package:equatable/equatable.dart';
import 'package:quran/quran.dart' as quran;

/// The verse where the reading of a surah stopped.
class SurahPlace extends Equatable {
  final int surah;
  final int ayah;

  const SurahPlace(this.surah, this.ayah);

  /// Reads `15:27`; null when it is not a verse of the Quran.
  static SurahPlace? tryParse(String? value) {
    final parts = value?.split(':');
    if (parts == null || parts.length != 2) return null;
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    if (surah == null || surah < 1 || surah > quran.totalSurahCount) {
      return null;
    }
    if (ayah == null || ayah < 1 || ayah > quran.getVerseCount(surah)) {
      return null;
    }
    return SurahPlace(surah, ayah);
  }

  @override
  List<Object?> get props => [surah, ayah];

  @override
  String toString() => '$surah:$ayah';
}
