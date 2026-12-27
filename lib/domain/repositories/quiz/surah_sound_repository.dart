import '../../entities/quiz/surah_sound.dart';

/// The audio of the imam, verse by verse, to learn a surah by ear.
abstract class SurahSoundRepository {
  /// The size of the download of [surah], in millions of bytes.
  double megabytes(int surah);

  /// Where the audio of [surah] is at, now and at each change.
  Stream<SurahSound> watch(int surah);

  /// Asks for the files of [surah], over those already there.
  Future<void> download(int surah);
}
