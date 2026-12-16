import 'dart:async';

/// Counts a Mushaf page as read for the daily practice once it stayed on
/// screen for [minimum], with or without a reading goal.
///
/// The reader tells it which page is shown and whether it is visible (app
/// in the foreground, no other screen on top); each page shown long enough
/// is reported once through [onPageRead]. Pure Dart: timers come from
/// `dart:async`, so tests drive them with `fake_async`.
class PracticePageTimer {
  /// Long enough to tell a page read from a page flipped past.
  static const Duration defaultMinimum = Duration(seconds: 5);

  final Duration minimum;
  final void Function(int page) _onPageRead;

  int? _page;
  bool _visible = true;
  bool _counted = false;
  Timer? _timer;

  PracticePageTimer({
    required void Function(int page) onPageRead,
    this.minimum = defaultMinimum,
  }) : _onPageRead = onPageRead;

  /// [page] is now the page on screen.
  void onPageShown(int page) {
    if (page == _page) return;
    _page = page;
    _counted = false;
    _restart();
  }

  /// The reader becomes visible or hidden. Hiding stops the count; showing
  /// the same page again starts it from zero.
  void setVisible(bool visible) {
    if (visible == _visible) return;
    _visible = visible;
    _restart();
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
  }

  void _restart() {
    _timer?.cancel();
    _timer = null;
    final page = _page;
    if (page == null || !_visible || _counted) return;
    _timer = Timer(minimum, () {
      _timer = null;
      _counted = true;
      _onPageRead(page);
    });
  }
}
