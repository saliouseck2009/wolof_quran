import '../entities/corrected_surah_audio.dart';

/// The surahs of this phone whose audio was corrected online since.
abstract class CorrectedAudioRepository {
  /// The downloaded surahs that still have their old files, in the order of
  /// the Quran. Reads the files, never the network.
  Future<List<CorrectedSurahAudio>> outdatedSurahs(String reciterId);

  /// The surahs for which the person closed the message.
  Future<Set<int>> dismissedSurahs(String reciterId);

  Future<void> dismiss(String reciterId, Iterable<int> surahNumbers);
}
