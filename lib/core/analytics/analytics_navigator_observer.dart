import 'package:flutter/widgets.dart';

import '../navigation/covered_page_route.dart';
import '../navigation/surah_detail_arguments.dart';
import 'analytics.dart';

/// One screen view each time a named page comes to the front.
class AnalyticsNavigatorObserver extends NavigatorObserver {
  final AnalyticsService Function() _service;

  AnalyticsNavigatorObserver([AnalyticsService Function()? service])
    : _service = service ?? (() => analytics);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // Nobody sees it yet.
    if (route is! CoveredPageRoute) _show(route);
    _openSurah(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute == null) return;
    _show(newRoute);
    _openSurah(newRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // Closing a sheet or a dialog leaves the same page on screen.
    if (route is PageRoute && previousRoute != null) _show(previousRoute);
  }

  void _show(Route<dynamic> route) {
    final name = route.settings.name;
    if (route is! PageRoute || name == null) return;
    _service().logScreen(name == '/' ? 'home' : name.replaceFirst('/', ''));
  }

  void _openSurah(Route<dynamic> route) {
    if (route.settings.name != '/surah-detail') return;
    final surah = switch (route.settings.arguments) {
      SurahDetailArguments(:final surahNumber) => surahNumber,
      final int number => number,
      {'surahNumber': final int number} => number,
      _ => null,
    };
    if (surah == null) return;
    _service().logEvent(AnalyticsEvents.surahOpen, surahParameters(surah));
  }
}
