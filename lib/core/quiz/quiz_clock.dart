import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../reading/local_date.dart';

/// The only way the quiz reads the time.
///
/// Wraps a [Clock] (the zone clock of `package:clock` by default, so tests
/// can use `withClock`) and, in debug builds only, a shift of whole days to
/// try the revision of tomorrow by hand.
class QuizClock {
  final Clock? _clock;
  int _debugDays = 0;

  /// [clock] defaults to the current zone's clock.
  QuizClock({Clock? clock}) : _clock = clock;

  /// Local time now, shifted by the debug days.
  DateTime now() {
    final real = (_clock ?? clock).now().toLocal();
    if (_debugDays == 0) return real;
    // Shift calendar days, not 24-hour durations: across a daylight saving
    // change a duration could land on the same day or skip one.
    return DateTime(
      real.year,
      real.month,
      real.day + _debugDays,
      real.hour,
      real.minute,
      real.second,
      real.millisecond,
      real.microsecond,
    );
  }

  /// Now, in UTC, for stored instants.
  DateTime nowUtc() => now().toUtc();

  /// The local calendar day now: the day an answer counts for.
  LocalDate today() => LocalDate.fromDateTime(now());

  /// Days added by [advanceDebugDays]; always 0 in release builds.
  int get debugDays => _debugDays;

  /// Moves the quiz clock [days] calendar days ahead. Ignored in release
  /// builds.
  void advanceDebugDays([int days = 1]) {
    if (kReleaseMode) return;
    _debugDays += days;
  }

  void resetDebugDays() => _debugDays = 0;
}
