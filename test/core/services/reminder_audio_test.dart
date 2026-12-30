import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:wolof_quran/core/services/audio_coordinator.dart';
import 'package:wolof_quran/core/services/quiz_recitation_player.dart';
import 'package:wolof_quran/core/services/reminder_audio.dart';
import 'package:wolof_quran/core/services/tafsir_verse_player.dart';

class _Tafsir implements TafsirAudioPort {
  @override
  TafsirSnapshot capture() => const TafsirSnapshot(
    revision: 0,
    audio: null,
    position: Duration.zero,
    wasPlaying: false,
  );

  @override
  bool matches(TafsirSnapshot snapshot) => true;

  @override
  void setQuizAudioActive(bool active) {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}
}

class _Player extends QuizRecitationPlayer {
  final positions = StreamController<Duration>.broadcast(sync: true);
  final states = StreamController<PlayerState>.broadcast(sync: true);

  @override
  bool isPlaying = false;

  @override
  Stream<Duration> get positionStream => positions.stream;

  @override
  Stream<PlayerState> get playerStateStream => states.stream;

  @override
  Duration? get duration => const Duration(seconds: 10);

  @override
  Future<void> playFiles(List<String> paths) async {}

  @override
  Future<void> stop() async => isPlaying = false;
}

void main() {
  late _Player player;
  late DefaultReminderAudio audio;

  setUp(() {
    player = _Player();
    final coordinator = AudioCoordinator(tafsir: _Tafsir(), quiz: player);
    audio = DefaultReminderAudio(
      verses: () =>
          (surah, start, end) async => [File('/$surah-$start.mp3')],
      coordinator: coordinator,
      player: player,
      tafsir: TafsirVersePlayer(
        findFile: (surah, ayah, _) async =>
            (path: '/t/$surah-$ayah.mp3', duration: null),
        coordinator: coordinator,
        player: player,
      ),
    );
  });

  test('a recitation tells how much was heard, until it ends', () async {
    await audio.playRecitation('113:2', 113, 2, 2);
    // Still the place of the sound before, while this one loads.
    player.positions.add(const Duration(seconds: 9));
    expect(audio.heard.value, 0);

    player.isPlaying = true;
    player.positions.add(const Duration(seconds: 4));
    expect(audio.heard.value, 0.4);

    await pumpEventQueue();
    player.states.add(PlayerState(true, ProcessingState.completed));
    await pumpEventQueue();
    expect(audio.playing.value, isNull);
    expect(audio.heard.value, 0);
  });

  test('so does a tafsir, until it is stopped', () async {
    unawaited(audio.playTafsir(113, 2));
    await pumpEventQueue();
    player.isPlaying = true;
    player.positions.add(const Duration(seconds: 5));
    expect((audio.playing.value, audio.heard.value), ('tafsir:113:2', 0.5));

    await audio.stop();
    expect((audio.playing.value, audio.heard.value), (null, 0));
    player.positions.add(const Duration(seconds: 6));
    expect(audio.heard.value, 0);
  });
}
