import 'dart:async';

/// Whether the Quran and the Wolof are offered as separate recordings, from
/// the `audio_separate` key of the remote config.
///
/// What is received while something is heard waits for its end: a voice is
/// never taken away in the middle of a surah.
class AudioSeparateSwitch {
  AudioSeparateSwitch({
    required bool Function() received,
    required Stream<void> receptions,
    required bool Function() isHeard,
    required Stream<void> stops,
  }) : _received = received,
       _isHeard = isHeard,
       _isOpen = received() {
    _subscriptions = [
      receptions.listen((_) => _apply()),
      stops.listen((_) => _apply()),
    ];
  }

  final bool Function() _received;
  final bool Function() _isHeard;
  final _changes = StreamController<void>.broadcast();
  late final List<StreamSubscription<void>> _subscriptions;
  bool _isOpen;

  bool get isOpen => _isOpen;

  /// Emits after each change of [isOpen].
  Stream<void> get changes => _changes.stream;

  void _apply() {
    if (_received() == _isOpen || _isHeard()) return;
    _isOpen = !_isOpen;
    _changes.add(null);
  }

  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _changes.close();
  }
}
