import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/analytics/analytics.dart';

enum AnalyticsConsent { undecided, granted, denied }

/// The user's answer about usage statistics. Nothing is sent until it is
/// [AnalyticsConsent.granted], and it can change at any time in the
/// settings.
class AnalyticsConsentCubit extends Cubit<AnalyticsConsent> {
  static const String storageKey = 'analytics_consent';

  final SharedPreferences _prefs;
  final AnalyticsService _service;

  AnalyticsConsentCubit({
    required SharedPreferences prefs,
    required AnalyticsService service,
  }) : _prefs = prefs,
       _service = service,
       super(_read(prefs)) {
    if (state == AnalyticsConsent.granted) _service.setEnabled(true);
  }

  static AnalyticsConsent _read(SharedPreferences prefs) =>
      switch (prefs.getBool(storageKey)) {
        true => AnalyticsConsent.granted,
        false => AnalyticsConsent.denied,
        null => AnalyticsConsent.undecided,
      };

  Future<void> answer({required bool agreed}) async {
    emit(agreed ? AnalyticsConsent.granted : AnalyticsConsent.denied);
    await _prefs.setBool(storageKey, agreed);
    await _service.setEnabled(agreed);
  }
}
