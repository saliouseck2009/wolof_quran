import 'package:wolof_quran/core/analytics/analytics_service.dart';

/// Keeps what would have been sent.
class RecordingAnalyticsService implements AnalyticsService {
  final List<(String, Map<String, Object?>)> events = [];
  final List<String> screens = [];
  final Map<String, String?> properties = {};
  final List<Object> errors = [];
  final List<bool> switches = [];

  List<String> get names => [for (final (name, _) in events) name];

  @override
  Future<void> setEnabled(bool enabled) async => switches.add(enabled);

  @override
  void logEvent(String name, [Map<String, Object?> parameters = const {}]) =>
      events.add((name, parameters));

  @override
  void logScreen(String name) => screens.add(name);

  @override
  void setUserProperty(String name, String? value) => properties[name] = value;

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) =>
      errors.add(error);
}
