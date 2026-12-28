import '../../entities/quiz/quiz_audio_storage.dart';

/// The recitation files of the quiz on the phone (FunAudioStockage).
abstract class QuizAudioStorageRepository {
  Future<QuizAudioStorageState> state();

  /// « Seulement en Wi-Fi »: applied to the lots already queued.
  Future<void> setWifiOnly(bool wifiOnly);

  /// Queues the missing verses of a juz (FunAudioJuz). Only when the user
  /// asks: a juz weighs about 40 MB.
  Future<void> downloadJuz(int juz, {required bool wifiOnly});

  /// « Garder les versets écoutés » off: removes the verses that came more
  /// than seven days ago, except those of the juz downloaded on purpose.
  Future<void> removeListenedVerses();

  /// « Vider le cache audio »: every file and the queued downloads.
  Future<void> clear();
}
