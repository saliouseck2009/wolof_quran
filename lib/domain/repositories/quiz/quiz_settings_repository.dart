import '../../entities/quiz/quiz_settings.dart';

abstract class QuizSettingsRepository {
  Future<QuizSettings> settings();

  Future<void> save(QuizSettings settings);

  /// Back to the defaults, for « Recommencer à zéro ».
  Future<void> reset();
}
