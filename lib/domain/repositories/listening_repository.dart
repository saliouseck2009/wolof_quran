import '../entities/arriving_audio.dart';
import '../entities/audio_mode.dart';
import '../entities/ayah_audio.dart';

/// Hearing a surah without downloading it first: the app fetches its verses by
/// itself, and keeps them.
abstract class ListeningRepository {
  /// Whether the app may do so. Closed from a distance, it goes back to
  /// « Télécharger » before listening.
  bool get isOn;

  /// The surah of a reciter as it is heard in [mode], or as he is set. With
  /// [ayahs], only these verses are fetched. [from] is the first one heard.
  ///
  /// Throws a [FetchException] when nothing can be heard.
  Future<ArrivingAudio> open(
    String reciterId,
    int surah, {
    AudioMode? mode,
    Set<int>? ayahs,
    int from = 0,
  });

  /// Makes the first sound of this surah come sooner, if it is asked for.
  Future<void> prepare(String reciterId, int surah);

  /// The verses that are on the phone now, even of an incomplete surah.
  Future<List<AyahAudio>> versesThere(
    String reciterId,
    int surah, {
    AudioMode? mode,
    Set<int>? ayahs,
  });

  /// The surahs the app fetched by itself up to their last verse.
  Future<Set<int>> completeSurahs(String reciterId);

  /// Whether the person must agree before so much is downloaded: on mobile
  /// data, the first time, then each time it is above the limit.
  bool needsAnswer(int bytes);

  /// Whether the person agreed to use mobile data without being asked each
  /// time, below the limit.
  bool get isMobileDataAllowed;
  Future<void> allowMobileData(bool isAllowed);
}
