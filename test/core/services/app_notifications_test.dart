import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/services/app_notifications.dart';
import 'package:wolof_quran/core/services/reading_reminder_service.dart';

class _FakePlatform implements NotificationPlatform {
  final Map<int, (ScheduledReminder, NotificationFeature)> pending = {};
  void Function(String payload)? onTap;
  String? launch;
  int initializations = 0;

  @override
  Future<void> initialize(void Function(String payload) onTap) async {
    initializations++;
    this.onTap = onTap;
  }

  @override
  Future<String?> launchPayload() async => launch;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<List<int>> pendingIds() async => pending.keys.toList();

  @override
  Future<void> cancel(int id) async => pending.remove(id);

  @override
  Future<void> schedule(
    ScheduledReminder reminder,
    NotificationFeature feature,
  ) async => pending[reminder.id] = (reminder, feature);
}

ScheduledReminder _reminder(int id, String payload) => ScheduledReminder(
  id: id,
  title: 't',
  body: 'b',
  at: DateTime(2026, 12, 17, 6, 30),
  payload: payload,
);

void main() {
  late _FakePlatform platform;
  late AppNotifications notifications;
  late FeatureReminderScheduler reading;
  late FeatureReminderScheduler quiz;

  setUp(() {
    platform = _FakePlatform();
    notifications = AppNotifications(platform: platform);
    reading = LocalNotificationsReminderScheduler(notifications);
    quiz = FeatureReminderScheduler(notifications, NotificationFeature.quiz);
  });

  test('rescheduling the reading reminders keeps the quiz one', () async {
    await quiz.schedule(_reminder(20000, 'quiz:qdj'));
    await reading.schedule(_reminder(390, 'goal:a'));

    await reading.cancelAll();

    expect(platform.pending.keys, [20000]);
    expect(platform.pending[20000]!.$2.channelId, 'quiz_reminders');
  });

  test('rescheduling the quiz keeps the reading reminders', () async {
    await reading.schedule(_reminder(390, 'goal:a'));
    await reading.schedule(_reminder(1830, 'goals'));
    await quiz.schedule(_reminder(20001, 'quiz:qdj'));

    await quiz.cancelAll();

    expect(platform.pending.keys, unorderedEquals([390, 1830]));
    expect(platform.pending[390]!.$2.channelId, 'reading_reminders');
  });

  test('an id outside the feature is refused', () async {
    expect(
      () => quiz.schedule(_reminder(390, 'quiz:qdj')),
      throwsArgumentError,
    );
  });

  test('taps go to their feature only', () async {
    final readingTaps = <String>[];
    final quizTaps = <String>[];
    reading.taps.listen(readingTaps.add);
    quiz.taps.listen(quizTaps.add);
    await notifications.initialize();

    platform.onTap!('quiz:qdj');
    platform.onTap!('goal:a');
    platform.onTap!('goals');
    await pumpEventQueue();

    expect(quizTaps, ['quiz:qdj']);
    expect(readingTaps, ['goal:a', 'goals']);
  });

  test('the tap that launched the app waits for its first listener', () async {
    platform.launch = 'quiz:qdj';
    await notifications.initialize();
    final quizTaps = <String>[];
    final readingTaps = <String>[];
    reading.taps.listen(readingTaps.add);
    await pumpEventQueue();

    quiz.taps.listen(quizTaps.add);
    await pumpEventQueue();

    expect(quizTaps, ['quiz:qdj']);
    expect(readingTaps, isEmpty);
  });

  test('the plugin is initialized once', () async {
    await reading.initialize();
    await quiz.initialize();
    await reading.requestPermission();
    await quiz.cancelAll();
    expect(platform.initializations, 1);
  });

  test('payload features', () {
    expect(NotificationFeature.ofPayload('quiz:qdj'), NotificationFeature.quiz);
    expect(
      NotificationFeature.ofPayload('goal:x'),
      NotificationFeature.reading,
    );
    expect(NotificationFeature.ofPayload('goals'), NotificationFeature.reading);
    for (final feature in NotificationFeature.values) {
      for (final other in NotificationFeature.values) {
        if (feature == other) continue;
        expect(
          feature.firstId > other.lastId || feature.lastId < other.firstId,
          isTrue,
          reason: 'ranges overlap',
        );
      }
    }
  });
}
