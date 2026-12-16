import '../../../core/services/app_notifications.dart';
import '../../../core/services/reading_reminder_service.dart';
import '../../../domain/entities/quiz/quiz_reminder_plan.dart';
import '../../../domain/usecases/quiz/quiz_reminder_usecases.dart';

/// The quiz reminders in the app's shared notifications (quiz ids and
/// channel): cancelling them never touches the reading reminders.
class NotificationQuizReminderSink implements QuizReminderSink {
  final AppNotifications _notifications;

  NotificationQuizReminderSink(this._notifications);

  @override
  Future<void> cancelAll() =>
      _notifications.cancelFeature(NotificationFeature.quiz);

  @override
  Future<void> schedule(QuizReminder reminder) => _notifications.schedule(
    ScheduledReminder(
      id: reminder.id,
      title: reminder.title,
      body: reminder.body,
      at: reminder.at,
      payload: reminder.payload,
    ),
    NotificationFeature.quiz,
  );

  @override
  Future<bool> requestPermission() => _notifications.requestPermission();
}
