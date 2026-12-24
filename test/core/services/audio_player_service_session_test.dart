import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';

class _FakeAudioSession extends Fake implements AudioSession {
  final interruptions = StreamController<AudioInterruptionEvent>.broadcast();
  final noisy = StreamController<void>.broadcast();
  final configurations = <AudioSessionConfiguration>[];
  final activations = <bool>[];

  @override
  Future<void> configure(AudioSessionConfiguration configuration) async {
    configurations.add(configuration);
  }

  @override
  Future<bool> setActive(
    bool active, {
    AVAudioSessionSetActiveOptions? avAudioSessionSetActiveOptions,
    AndroidAudioFocusGainType? androidAudioFocusGainType,
    AndroidAudioAttributes? androidAudioAttributes,
    bool? androidWillPauseWhenDucked,
    AudioSessionConfiguration fallbackConfiguration =
        const AudioSessionConfiguration.music(),
  }) async {
    activations.add(active);
    return true;
  }

  @override
  Stream<AudioInterruptionEvent> get interruptionEventStream =>
      interruptions.stream;

  @override
  Stream<void> get becomingNoisyEventStream => noisy.stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The service is a singleton: its session is opened once for the file.
  final session = _FakeAudioSession();
  final service = AudioPlayerService();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    service.openAudioSession = () async => session;
    await service.initialize();
  });

  /// Asks for playback; without a source the future of the player never ends.
  Future<void> startPlaying() async {
    unawaited(service.resume());
    await pumpEventQueue();
    expect(service.nativePlaying, isTrue);
  }

  test('opening the app leaves the audio of the other apps alone', () {
    expect(session.configurations, hasLength(1));
    expect(
      session.configurations.single.avAudioSessionCategory,
      AVAudioSessionCategory.playback,
    );
    expect(session.activations, isEmpty);
  });

  test('an interruption pauses the tafsir', () async {
    await startPlaying();
    session.interruptions.add(
      AudioInterruptionEvent(true, AudioInterruptionType.pause),
    );
    await pumpEventQueue();
    expect(service.nativePlaying, isFalse);
  });

  test('another app taking the audio for good pauses the tafsir', () async {
    await startPlaying();
    session.interruptions.add(
      AudioInterruptionEvent(true, AudioInterruptionType.unknown),
    );
    await pumpEventQueue();
    expect(service.nativePlaying, isFalse);
  });

  test('unplugging the headset pauses the tafsir', () async {
    await startPlaying();
    session.noisy.add(null);
    await pumpEventQueue();
    expect(service.nativePlaying, isFalse);
  });
}
