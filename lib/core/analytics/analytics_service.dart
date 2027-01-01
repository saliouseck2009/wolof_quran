/// Usage statistics and crash reports.
///
/// Nothing leaves the phone until [setEnabled] is called with `true`, which
/// only happens once the user agreed. Every method is fire-and-forget: it
/// never throws and never delays the caller.
abstract class AnalyticsService {
  Future<void> setEnabled(bool enabled);

  /// [parameters] hold short codes and numbers only, never a text the user
  /// typed (search, goal name, player name).
  void logEvent(String name, [Map<String, Object?> parameters = const {}]);

  /// While disabled, only the last page is remembered: the one on screen when
  /// the user agrees.
  void logScreen(String name);

  /// Remembered while disabled, and sent once the user agrees.
  void setUserProperty(String name, String? value);

  void recordError(Object error, StackTrace? stack, {bool fatal = false});
}

/// Sends nothing: tests, desktop, builds that are not for the stores.
class NoopAnalyticsService implements AnalyticsService {
  const NoopAnalyticsService();

  @override
  Future<void> setEnabled(bool enabled) async {}

  @override
  void logEvent(String name, [Map<String, Object?> parameters = const {}]) {}

  @override
  void logScreen(String name) {}

  @override
  void setUserProperty(String name, String? value) {}

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) {}
}
