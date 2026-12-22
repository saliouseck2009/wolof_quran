import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/services/app_notifications.dart';
import '../../../service_locator.dart';
import 'daily_question_page.dart';
import 'quiz_entry_page.dart';

/// Payloads of the quiz notifications.
class QuizNotificationPayload {
  const QuizNotificationPayload._();

  /// The daily reminder: opens the question of the day.
  static const String dailyQuestion = 'quiz:qdj';
}

/// Opens the quiz when one of its notifications is tapped, whether the tap
/// launched the app or found it running: the quiz home, then the question
/// of the day on top, so « back » returns to the quiz home, then to the
/// app.
class QuizNotificationTaps extends StatefulWidget {
  final Widget child;
  final AppNotifications? notifications;
  final GlobalKey<NavigatorState>? navigatorKey;

  const QuizNotificationTaps({
    super.key,
    required this.child,
    this.notifications,
    this.navigatorKey,
  });

  @override
  State<QuizNotificationTaps> createState() => _QuizNotificationTapsState();
}

class _QuizNotificationTapsState extends State<QuizNotificationTaps> {
  StreamSubscription<String>? _taps;

  @override
  void initState() {
    super.initState();
    try {
      final notifications = widget.notifications ?? locator<AppNotifications>();
      _taps = notifications.taps(NotificationFeature.quiz).listen(_onTap);
      // Reads the tap that launched the app, if any.
      unawaited(notifications.initialize().catchError((Object _) {}));
    } catch (_) {
      // No notification support on this platform.
    }
  }

  void _onTap(String payload) {
    final navigator =
        (widget.navigatorKey ?? AppRoutes.navigatorKey).currentState;
    if (navigator == null) return;
    analytics.logEvent(AnalyticsEvents.reminderOpen, {'kind': 'quiz'});
    if (payload == QuizNotificationPayload.dailyQuestion) {
      navigator.pushNamed(
        QuizEntryPage.routeName,
        arguments: const QuizEntryArguments(
          openAfter: DailyQuestionPage.routeName,
        ),
      );
    } else {
      navigator.pushNamed(QuizEntryPage.routeName);
    }
  }

  @override
  void dispose() {
    _taps?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
