import '../../entities/quiz/quiz_audio_storage.dart';

/// The recitation files of the quiz on the phone (FunAudioStockage).
abstract class QuizAudioStorageRepository {
  Future<QuizAudioStorageState> state();

  /// « Seulement en Wi-Fi »: applied to the lots already queued.
  Future<void> setWifiOnly(bool wifiOnly);

  /// « Garder les versets écoutés » off: removes the cached verses that
  /// belong to no Devine lot. Returns how many were removed.
  Future<int> removeListenedVerses();

  /// « Vider le cache audio »: every file and the queued downloads.
  Future<void> clear();
}
