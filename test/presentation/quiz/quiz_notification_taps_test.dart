import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/core/services/app_notifications.dart';
import 'package:wolof_quran/core/services/reading_reminder_service.dart';
import 'package:wolof_quran/presentation/views/quiz/daily_question_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_entry_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_notification_taps.dart';

class _Platform implements NotificationPlatform {
  String? launch;
  void Function(String payload)? onTap;

  @override
  Future<void> initialize(void Function(String payload) onTap) async =>
      this.onTap = onTap;

  @override
  Future<String?> launchPayload() async => launch;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<List<int>> pendingIds() async => const [];

  @override
  Future<void> cancel(int id) async {}

  @override
  Future<void> schedule(
    ScheduledReminder reminder,
    NotificationFeature feature,
  ) async {}
}

void main() {
  Future<List<RouteSettings>> pump(
    WidgetTester tester,
    AppNotifications notifications,
  ) async {
    final key = GlobalKey<NavigatorState>();
    final pushed = <RouteSettings>[];
    await tester.pumpWidget(
      QuizNotificationTaps(
        notifications: notifications,
        navigatorKey: key,
        child: MaterialApp(
          navigatorKey: key,
          onGenerateRoute: (settings) {
            pushed.add(settings);
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => Text('${settings.name}'),
            );
          },
        ),
      ),
    );
    return pushed;
  }

  testWidgets('a tap that launched the app opens the question of the day', (
    tester,
  ) async {
    final platform = _Platform()
      ..launch = QuizNotificationPayload.dailyQuestion;
    final pushed = await pump(tester, AppNotifications(platform: platform));
    await tester.pumpAndSettle();

    final entry = pushed.last;
    expect(entry.name, QuizEntryPage.routeName);
    expect(
      (entry.arguments as QuizEntryArguments?)?.openAfter,
      DailyQuestionPage.routeName,
    );
  });

  testWidgets('a reading reminder tap does not open the quiz', (tester) async {
    final platform = _Platform();
    final pushed = await pump(tester, AppNotifications(platform: platform));
    await tester.pumpAndSettle();
    final before = pushed.length;

    platform.onTap!('goal:abc');
    await tester.pumpAndSettle();

    expect(pushed.length, before);
  });
}
