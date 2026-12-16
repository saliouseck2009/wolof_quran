import 'package:wolof_quran/domain/entities/quiz/quiz_reminder_plan.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_settings_repository.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_reminder_usecases.dart';

class FakeQuizSettingsRepository implements QuizSettingsRepository {
  QuizSettings value;

  FakeQuizSettingsRepository([this.value = const QuizSettings()]);

  @override
  Future<QuizSettings> settings() async => value;

  @override
  Future<void> save(QuizSettings settings) async => value = settings;

  @override
  Future<void> reset() async => value = const QuizSettings();
}

class FakeQuizReminderSink implements QuizReminderSink {
  final List<QuizReminder> scheduled = [];
  bool permission = true;
  int cancels = 0;

  @override
  Future<void> cancelAll() async {
    cancels++;
    scheduled.clear();
  }

  @override
  Future<bool> requestPermission() async => permission;

  @override
  Future<void> schedule(QuizReminder reminder) async => scheduled.add(reminder);
}
