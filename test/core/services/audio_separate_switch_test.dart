import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/services/audio_separate_switch.dart';

void main() {
  test('what comes while something is heard waits for its end', () async {
    var received = false;
    var isHeard = false;
    final receptions = StreamController<void>.broadcast(sync: true);
    final stops = StreamController<void>.broadcast(sync: true);
    final gate = AudioSeparateSwitch(
      received: () => received,
      receptions: receptions.stream,
      isHeard: () => isHeard,
      stops: stops.stream,
    );
    var changes = 0;
    gate.changes.listen((_) => changes++);
    expect(gate.isOpen, isFalse);

    received = true;
    receptions.add(null);
    expect(gate.isOpen, isTrue);

    isHeard = true;
    received = false;
    receptions.add(null);
    expect(gate.isOpen, isTrue);
    isHeard = false;
    stops.add(null);
    expect(gate.isOpen, isFalse);

    // Closed, then opened again before the end: nothing happened.
    isHeard = true;
    received = true;
    receptions.add(null);
    received = false;
    receptions.add(null);
    isHeard = false;
    stops.add(null);
    await pumpEventQueue();
    expect(changes, 2);
    await gate.dispose();
  });
}
