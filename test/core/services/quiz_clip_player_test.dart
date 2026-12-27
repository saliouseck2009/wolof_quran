import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:wolof_quran/core/services/audio_coordinator.dart';
import 'package:wolof_quran/core/services/quiz_clip_player.dart';
import 'package:wolof_quran/core/services/quiz_recitation_player.dart';

class _Tafsir implements TafsirAudioPort {
  bool quizActive = false;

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
  void setQuizAudioActive(bool active) => quizActive = active;

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}
}

class _Player extends QuizRecitationPlayer {
  final positions = StreamController<Duration>.broadcast(sync: true);
  final states = StreamController<PlayerState>.broadcast(sync: true);
  final played = <String>[];
  int stops = 0;

  /// The loading of each file waits for it.
  Completer<void>? loading;
  bool broken = false;

  @override
  Stream<Duration> get positionStream => positions.stream;

  @override
  Stream<PlayerState> get playerStateStream => states.stream;

  @override
  Duration? get duration => const Duration(seconds: 10);

  @override
  Future<void> playFiles(List<String> paths) async {
    played.add(paths.single);
    await loading?.future;
    if (broken) throw PlayerException(1, 'unreadable', null);
  }

  @override
  Future<void> stop() async => stops++;
}

void main() {
  late _Tafsir tafsir;
  late _Player player;
  late DefaultQuizClipPlayer clips;

  setUp(() {
    tafsir = _Tafsir();
    player = _Player();
    clips = DefaultQuizClipPlayer(
      coordinator: AudioCoordinator(tafsir: tafsir, quiz: player),
      player: player,
    );
  });

  test('a clip shows how far it is, then gives the audio back', () async {
    expect(await clips.play('a', '/a.mp3'), isTrue);
    expect((clips.playing.value, tafsir.quizActive), ('a', true));
    player.positions.add(const Duration(seconds: 4));
    expect(clips.heard.value, 0.4);

    player.states.add(PlayerState(true, ProcessingState.completed));
    await pumpEventQueue();
    expect((clips.playing.value, clips.heard.value), (null, 0));
    expect((tafsir.quizActive, player.stops), (false, 1));
  });

  test('a call or headphones taken off end the clip', () async {
    await clips.play('a', '/a.mp3');
    player.states.add(PlayerState(false, ProcessingState.ready));
    await pumpEventQueue();
    expect((clips.playing.value, tafsir.quizActive), (null, false));
  });

  test('another clip takes over: the audio stays with the quiz', () async {
    await clips.play('a', '/a.mp3');
    await clips.play('b', '/b.mp3');
    expect((clips.playing.value, player.stops), ('b', 0));
    expect(tafsir.quizActive, isTrue);
    // Too late to stop the first one.
    await clips.stop('a');
    expect(clips.playing.value, 'b');
    await clips.stop('b');
    expect((clips.playing.value, tafsir.quizActive), (null, false));
  });

  test(
    'clips touched one after the other: only the last one is left',
    () async {
      player.loading = Completer();
      final first = clips.play('a', '/a.mp3');
      await pumpEventQueue();
      final second = clips.play('b', '/b.mp3');
      await pumpEventQueue();
      player.loading!.complete();
      expect(await first, isTrue);
      expect(await second, isTrue);
      expect(clips.playing.value, 'b');
      await clips.stop();
      expect(tafsir.quizActive, isFalse);
    },
  );

  test('left while it loads: nothing is held', () async {
    player.loading = Completer();
    final played = clips.play('a', '/a.mp3');
    await pumpEventQueue();
    await clips.stop();
    player.loading!.complete();
    expect(await played, isTrue);
    expect((clips.playing.value, tafsir.quizActive), (null, false));
    player.states.add(PlayerState(true, ProcessingState.completed));
    expect(clips.playing.value, isNull);
  });

  test('left before the audio is given', () async {
    final played = clips.play('a', '/a.mp3');
    await clips.stop();
    expect(await played, isTrue);
    await pumpEventQueue();
    expect(player.played, isEmpty);
    expect(tafsir.quizActive, isFalse);
  });

  test('a file that cannot be read', () async {
    player.broken = true;
    expect(await clips.play('a', '/a.mp3'), isFalse);
    expect((clips.playing.value, tafsir.quizActive), (null, false));
  });
}
