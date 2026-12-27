import '../entities/audio_mode.dart';
import '../entities/surah_audio_status.dart';
import '../entities/ayah_audio.dart';

/// Repository interface for managing audio downloads and playback
abstract class AudioRepository {
  /// Download audio for a specific surah and reciter
  Future<void> downloadSurahAudio(
    String reciterId,
    int surahNumber, {
    Function(double progress)? onProgress,
  });

  /// Check if surah audio is downloaded
  Future<bool> isSurahAudioDownloaded(String reciterId, int surahNumber);

  /// Get download status for a surah
  Future<SurahAudioStatus> getSurahAudioStatus(
    String reciterId,
    int surahNumber,
  );

  /// Get all downloaded surahs for a reciter
  Future<List<int>> getDownloadedSurahs(String reciterId);

  /// Get ayah audio files for a surah, as the setting of the reciter says, or
  /// in [mode] for this time only. Empty when a part is not on the phone.
  Future<List<AyahAudio>> getAyahAudios(
    String reciterId,
    int surahNumber, {
    AudioMode? mode,
  });

  /// Build or refresh local ayah duration cache for a surah.
  Future<void> warmUpAyahDurations(String reciterId, int surahNumber);

  /// Delete downloaded audio for a surah
  Future<void> deleteSurahAudio(String reciterId, int surahNumber);

  /// This reciter does not need the Wolof of this surah any more. It is
  /// shared: true when nobody keeps it now, so that it no longer counts as
  /// downloaded.
  Future<bool> releaseWolof(String reciterId, int surahNumber);

  /// Get local path for surah audio directory
  Future<String> getSurahAudioPath(String reciterId, int surahNumber);
}
