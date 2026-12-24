import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_settings_repository.dart';
import 'quiz_reminder_usecases.dart';

/// « Recommencer à zéro » (FunReset): erases games, answers, review cards,
/// stars, medals and daily picks, and what the quiz already showed once
/// (reminder offer, new medals). Kept: the days of practice (gap 9), the
/// user's settings (reminder, vibrations, sounds, helps) and everything
/// outside the quiz.
class ResetQuizUseCase {
  final QuizProgressRepository _progress;
  final QuizSettingsRepository _settings;
  final SyncQuizReminderUseCase _syncReminder;

  ResetQuizUseCase(this._progress, this._settings, this._syncReminder);

  Future<void> call() async {
    await _progress.clear();
    final settings = await _settings.settings();
    await _settings.save(
      settings.copyWith(reminderOffered: false, medalsSeen: const {}),
    );
    // The texts of the coming reminders depended on the erased cards.
    await _syncReminder();
  }
}
