import 'dart:async';
import 'dart:developer';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import 'analytics_service.dart';

/// Google Analytics and Crashlytics. Firebase only starts when the user has
/// agreed; until then the manifests keep the collection off.
class FirebaseAnalyticsService implements AnalyticsService {
  final FirebaseOptions _options;
  final Map<String, String?> _userProperties = {};

  bool _enabled = false;

  /// Calls run one after the other, so an event never overtakes the start
  /// of Firebase nor a withdrawn agreement.
  Future<void> _queue = Future.value();

  FirebaseAnalyticsService(this._options);

  @override
  Future<void> setEnabled(bool enabled) {
    if (enabled == _enabled) return _queue;
    _enabled = enabled;
    return _run(enabled ? _start : _stop);
  }

  Future<void> _start() async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: _options);
    final analytics = FirebaseAnalytics.instance;
    await analytics.setConsent(
      analyticsStorageConsentGranted: true,
      adStorageConsentGranted: false,
      adUserDataConsentGranted: false,
      adPersonalizationSignalsConsentGranted: false,
    );
    await analytics.setAnalyticsCollectionEnabled(true);
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
    for (final MapEntry(:key, :value) in _userProperties.entries) {
      await analytics.setUserProperty(name: key, value: value);
    }
  }

  Future<void> _stop() async {
    if (Firebase.apps.isEmpty) return;
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(false);
    await FirebaseCrashlytics.instance.deleteUnsentReports();
    final analytics = FirebaseAnalytics.instance;
    await analytics.setAnalyticsCollectionEnabled(false);
    // Forgets the identifier: a later agreement starts from a new one.
    await analytics.resetAnalyticsData();
  }

  @override
  void logEvent(String name, [Map<String, Object?> parameters = const {}]) {
    if (!_enabled) return;
    // Firebase only takes texts and numbers.
    final sent = <String, Object>{
      for (final MapEntry(:key, :value) in parameters.entries)
        if (value != null) key: value is bool ? (value ? 1 : 0) : value,
    };
    _run(
      () => FirebaseAnalytics.instance.logEvent(name: name, parameters: sent),
    );
  }

  @override
  void logScreen(String name) {
    if (!_enabled) return;
    _run(() => FirebaseAnalytics.instance.logScreenView(screenName: name));
  }

  @override
  void setUserProperty(String name, String? value) {
    if (_userProperties.containsKey(name) && _userProperties[name] == value) {
      return;
    }
    _userProperties[name] = value;
    if (!_enabled) return;
    _run(
      () =>
          FirebaseAnalytics.instance.setUserProperty(name: name, value: value),
    );
  }

  @override
  void recordError(Object error, StackTrace? stack, {bool fatal = false}) {
    if (!_enabled) return;
    _run(
      () =>
          FirebaseCrashlytics.instance.recordError(error, stack, fatal: fatal),
    );
  }

  Future<void> _run(Future<void> Function() call) =>
      _queue = _queue.then((_) => call()).catchError((Object error) {
        log('Analytics: call ignored — $error');
      });
}
