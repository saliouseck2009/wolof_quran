import '../entities/reminders/reminder_card.dart';

abstract class ReminderRepository {
  Future<ReminderCard?> dailyReminder({
    required String localDate,
    required String locale,
  });
  Future<List<ReminderCard>> feed({
    required String localDate,
    required String locale,
    required ReminderKind kind,
  });
  Future<List<ReminderCard>> favorites({required String locale});
  Future<void> markViewed(
    String id,
    DateTime at, {
    ReminderKind kind = ReminderKind.reminder,
  });
  Future<void> setKept(
    String id,
    DateTime? at, {
    ReminderKind kind = ReminderKind.reminder,
  });
  Future<bool> isKept(String id);
}
