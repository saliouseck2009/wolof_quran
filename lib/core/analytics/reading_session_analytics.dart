import 'package:clock/clock.dart';

import 'analytics.dart';

/// One stretch of reading in the Mushaf: from the moment it is on screen
/// until it is left or the app goes to the background.
class ReadingSessionAnalytics {
  /// Shorter visits are not reading.
  static const Duration minimum = Duration(seconds: 5);

  final AnalyticsService Function() _service;
  Stopwatch _time = clock.stopwatch()..start();
  int _pagesRead = 0;

  ReadingSessionAnalytics([AnalyticsService Function()? service])
    : _service = service ?? (() => analytics);

  void onPageRead() => _pagesRead++;

  /// Another page or a sheet above the Mushaf stops the time.
  void setVisible(bool visible) => visible ? _time.start() : _time.stop();

  void end({required bool withGoal}) {
    final elapsed = _time.elapsed;
    if (elapsed >= minimum) {
      _service().logEvent(AnalyticsEvents.mushafSession, {
        'seconds': elapsed.inSeconds,
        'pages_read': _pagesRead,
        'with_goal': withGoal,
      });
    }
    _time = clock.stopwatch();
    _pagesRead = 0;
  }
}
