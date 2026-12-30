import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reading_reminder_service.dart';

/// A part of the app that schedules local notifications. Each owns a range
/// of notification ids and is cancelled alone, so rescheduling one feature
/// never removes the notifications of another.
///
/// iOS keeps at most 64 pending notifications for the whole app. Reading
/// plans one per reminder time for 7 days, the quiz at most one a day for 7
/// days: a third feature must check the sum stays below 64.
enum NotificationFeature {
  /// Reading goal reminders: ids `day × 1440 + minute` over 7 days.
  reading(
    firstId: 0,
    lastId: 19999,
    payloadPrefix: null,
    channelId: 'reading_reminders',
    channelName: 'Reading reminders',
  ),

  /// The daily quiz reminder.
  quiz(
    firstId: 20000,
    lastId: 20999,
    payloadPrefix: 'quiz:',
    channelId: 'quiz_reminders',
    channelName: 'Quiz',
  );

  final int firstId;
  final int lastId;

  /// Start of the payloads of this feature; null for the feature that
  /// takes every other payload (reading, whose payloads predate this).
  final String? payloadPrefix;

  final String channelId;
  final String channelName;

  const NotificationFeature({
    required this.firstId,
    required this.lastId,
    required this.payloadPrefix,
    required this.channelId,
    required this.channelName,
  });

  bool owns(int id) => id >= firstId && id <= lastId;

  /// The feature a tapped notification belongs to.
  static NotificationFeature ofPayload(String payload) {
    for (final feature in values) {
      final prefix = feature.payloadPrefix;
      if (prefix != null && payload.startsWith(prefix)) return feature;
    }
    return reading;
  }
}

/// The device side of notifications, swapped for a fake in tests.
abstract class NotificationPlatform {
  /// Sets the plugin up; [onTap] gets the payload of each tapped
  /// notification while the app runs.
  Future<void> initialize(void Function(String payload) onTap);

  /// Payload of the notification whose tap launched the app, if any.
  Future<String?> launchPayload();

  Future<bool> requestPermission();

  Future<List<int>> pendingIds();

  Future<void> cancel(int id);

  Future<void> schedule(
    ScheduledReminder reminder,
    NotificationFeature feature,
  );
}

/// The only owner of the notifications plugin: one initialization, one
/// permission request, scheduling and cancelling per feature, and taps
/// routed to their feature.
class AppNotifications {
  final NotificationPlatform _platform;
  Future<void>? _initialized;

  final Map<NotificationFeature, StreamController<String>> _taps = {};

  /// Taps received while no one listened to their feature yet (the tap
  /// that launched the app arrives before the screens subscribe).
  final Map<NotificationFeature, List<String>> _waiting = {};

  AppNotifications({NotificationPlatform? platform})
    : _platform = platform ?? FlutterNotificationPlatform();

  Future<void> initialize() => _initialized ??= _initialize();

  Future<void> _initialize() async {
    await _platform.initialize(_deliver);
    final launch = await _platform.launchPayload();
    if (launch != null && launch.isNotEmpty) _deliver(launch);
  }

  /// Taps on the notifications of [feature]. A tap received before the
  /// first listener is delivered to it.
  Stream<String> taps(NotificationFeature feature) =>
      _controller(feature).stream;

  StreamController<String> _controller(NotificationFeature feature) =>
      _taps.putIfAbsent(feature, () {
        late final StreamController<String> controller;
        controller = StreamController<String>.broadcast(
          onListen: () {
            final waiting = _waiting.remove(feature) ?? const [];
            // After the listener is attached.
            scheduleMicrotask(() => waiting.forEach(controller.add));
          },
        );
        return controller;
      });

  void _deliver(String payload) {
    if (payload.isEmpty) return;
    final feature = NotificationFeature.ofPayload(payload);
    final controller = _controller(feature);
    if (controller.hasListener) {
      controller.add(payload);
    } else {
      _waiting.putIfAbsent(feature, () => []).add(payload);
    }
  }

  Future<bool> requestPermission() async {
    await initialize();
    return _platform.requestPermission();
  }

  /// Cancels the pending notifications of [feature] only.
  Future<void> cancelFeature(NotificationFeature feature) async {
    await initialize();
    for (final id in await _platform.pendingIds()) {
      if (feature.owns(id)) await _platform.cancel(id);
    }
  }

  Future<void> schedule(
    ScheduledReminder reminder,
    NotificationFeature feature,
  ) async {
    if (!feature.owns(reminder.id)) {
      throw ArgumentError.value(
        reminder.id,
        'id',
        'outside the ids of ${feature.name}',
      );
    }
    await initialize();
    await _platform.schedule(reminder, feature);
  }
}

/// [ReminderScheduler] of one feature over [AppNotifications].
class FeatureReminderScheduler implements ReminderScheduler {
  final AppNotifications _notifications;
  final NotificationFeature feature;

  FeatureReminderScheduler(this._notifications, this.feature);

  @override
  Future<void> initialize() => _notifications.initialize();

  @override
  Stream<String> get taps => _notifications.taps(feature);

  @override
  Future<bool> requestPermission() => _notifications.requestPermission();

  /// Cancels every pending notification of this feature, and only those.
  @override
  Future<void> cancelAll() => _notifications.cancelFeature(feature);

  @override
  Future<void> schedule(ScheduledReminder reminder) =>
      _notifications.schedule(reminder, feature);
}

/// [NotificationPlatform] backed by flutter_local_notifications.
class FlutterNotificationPlatform implements NotificationPlatform {
  final FlutterLocalNotificationsPlugin _plugin;

  FlutterNotificationPlatform({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  @override
  Future<void> initialize(void Function(String payload) onTap) async {
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) onTap(payload);
      },
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  @override
  Future<String?> launchPayload() async {
    // A tap that launched the app is not delivered through the callback.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp != true) return null;
    return launch?.notificationResponse?.payload;
  }

  @override
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  @override
  Future<List<int>> pendingIds() async => [
    for (final request in await _plugin.pendingNotificationRequests())
      request.id,
  ];

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> schedule(
    ScheduledReminder reminder,
    NotificationFeature feature,
  ) async {
    // The reminder is an absolute instant, so the UTC location is exact
    // without knowing the device's zone name.
    final at = tz.TZDateTime.from(reminder.at, tz.UTC);
    await _plugin.zonedSchedule(
      id: reminder.id,
      title: reminder.title,
      body: reminder.body,
      payload: reminder.payload,
      scheduledDate: at,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          feature.channelId,
          feature.channelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
