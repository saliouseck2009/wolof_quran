// The fakes come from the packages under the Firebase plugins.
// ignore_for_file: depend_on_referenced_packages
import 'package:firebase_analytics_platform_interface/firebase_analytics_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/analytics/firebase_analytics_service.dart';

/// Keeps the calls that reach Google Analytics. Crashlytics has no fake: each
/// of its calls fails, as it may on a phone.
class _Google extends FirebaseAnalyticsPlatform {
  final List<String> calls = [];
  bool failsToStop = false;

  @override
  FirebaseAnalyticsPlatform delegateFor({
    required FirebaseApp app,
    Map<String, dynamic>? webOptions,
  }) => this;

  @override
  Future<void> setConsent({
    bool? adStorageConsentGranted,
    bool? analyticsStorageConsentGranted,
    bool? adPersonalizationSignalsConsentGranted,
    bool? adUserDataConsentGranted,
    bool? functionalityStorageConsentGranted,
    bool? personalizationStorageConsentGranted,
    bool? securityStorageConsentGranted,
  }) async {}

  @override
  Future<void> setAnalyticsCollectionEnabled(bool enabled) async {
    if (!enabled && failsToStop) throw StateError('not now');
    calls.add(enabled ? 'on' : 'off');
  }

  @override
  Future<void> resetAnalyticsData() async => calls.add('reset');

  @override
  Future<void> setUserProperty({
    required String name,
    required String? value,
    AnalyticsCallOptions? callOptions,
  }) async => calls.add('$name=$value');

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object?>? parameters,
    AnalyticsCallOptions? callOptions,
  }) async => calls.add(
    name == 'screen_view' ? 'screen ${parameters!['screen_name']}' : name,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  const options = FirebaseOptions(
    apiKey: '123',
    appId: '123',
    messagingSenderId: '123',
    projectId: '123',
  );
  // The plugin keeps the first one it gets.
  final google = _Google();
  FirebaseAnalyticsPlatform.instance = google;
  setUp(() {
    google
      ..calls.clear()
      ..failsToStop = false;
  });

  test('agreeing reports the page on screen, not those before it', () async {
    final service = FirebaseAnalyticsService(options)
      ..setUserProperty('theme_mode', 'dark')
      ..logScreen('surahs')
      ..logEvent('surah_open')
      ..logScreen('home');
    expect(google.calls, isEmpty);

    await service.setEnabled(true);
    expect(google.calls, ['on', 'theme_mode=dark', 'screen home']);

    // Only once, and the next pages as they come.
    service.logScreen('settings');
    await service.setEnabled(true);
    expect(google.calls.skip(3), ['screen settings']);
  });

  test('a person who had agreed has one view of the first page', () async {
    final service = FirebaseAnalyticsService(options);
    final started = service.setEnabled(true);
    service.logScreen('home');
    await started;
    await service.setEnabled(true);
    expect(google.calls, ['on', 'screen home']);
  });

  test('refusing stops everything, even when a step fails', () async {
    final service = FirebaseAnalyticsService(options);
    await service.setEnabled(true);
    google
      ..calls.clear()
      ..failsToStop = true;
    await service.setEnabled(false);
    expect(google.calls, ['reset']);

    google
      ..calls.clear()
      ..failsToStop = false;
    service
      ..logEvent('surah_open')
      ..logScreen('home');
    await service.setEnabled(true);
    await service.setEnabled(false);
    expect(google.calls, ['on', 'screen home', 'off', 'reset']);
  });
}
