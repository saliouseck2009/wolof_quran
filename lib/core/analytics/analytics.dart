import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import 'analytics_service.dart';
import 'firebase_analytics_service.dart';
import 'firebase_options.dart';

export 'analytics_events.dart';
export 'analytics_service.dart';

/// Only store builds send statistics. `--dart-define=ANALYTICS=true` turns
/// them on elsewhere (to check them in DebugView), `=false` turns them off
/// in a release build made for tests.
const bool analyticsBuild = bool.fromEnvironment(
  'ANALYTICS',
  defaultValue: kReleaseMode,
);

/// The registered service, or one that sends nothing (tests).
AnalyticsService get analytics =>
    GetIt.instance.isRegistered<AnalyticsService>()
    ? GetIt.instance<AnalyticsService>()
    : const NoopAnalyticsService();

AnalyticsService createAnalyticsService() {
  final options = AppFirebaseOptions.currentPlatform;
  if (options == null || !analyticsBuild) {
    return const NoopAnalyticsService();
  }
  return FirebaseAnalyticsService(options);
}

/// Reports the errors nobody caught, on top of what Flutter does already.
void reportUncaughtErrors() {
  final presentError = FlutterError.onError;
  FlutterError.onError = (details) {
    presentError?.call(details);
    analytics.recordError(details.exception, details.stack, fatal: true);
  };
  final previous = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    analytics.recordError(error, stack, fatal: true);
    return previous?.call(error, stack) ?? false;
  };
}
