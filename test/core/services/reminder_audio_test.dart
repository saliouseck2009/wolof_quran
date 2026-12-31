import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:wolof_quran/core/services/audio_coordinator.dart';
import 'package:wolof_quran/core/services/quiz_recitation_player.dart';
import 'package:wolof_quran/core/services/reminder_audio.dart';
import 'package:wolof_quran/core/services/tafsir_verse_player.dart';

class _Tafsir implements TafsirAudioPort {
  /// Set while the tafsir plays: it gives the audio when this completes.
  Completer<void>? handOver;

  @override
  TafsirSnapshot capture() => TafsirSnapshot(
    revision: 0,
    audio: null,
    position: Duration.zero,
    wasPlaying: handOver != null,
  );

  @override
  bool matches(TafsirSnapshot snapshot) => true;

  @override
  void setQuizAudioActive(bool active) {}

  @override
  Future<void> pause() async => handOver?.future;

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

  final played = <String>[];

  @override
  Future<void> playFiles(List<String> paths) async => played.addAll(paths);

  @override
  Future<void> stop() async => isPlaying = false;
}

void main() {
  late _Player player;
  late _Tafsir reader;
  late AudioCoordinator coordinator;
  late DefaultReminderAudio audio;

  setUp(() {
    player = _Player();
    coordinator = AudioCoordinator(tafsir: reader = _Tafsir(), quiz: player);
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

  group('stopped before it starts, a sound stays silent:', () {
    late Completer<TafsirVerseFile?> file;
    late TafsirVersePlayer tafsir;

    setUp(() {
      file = Completer();
      tafsir = TafsirVersePlayer(
        findFile: (_, ayah, _) => ayah == 1
            ? file.future
            : Future.value((path: '/2', duration: null)),
        coordinator: coordinator,
        player: player,
      );
    });

    test('a tafsir whose file is being prepared', () async {
      final playing = tafsir.play(1, 1);
      await tafsir.stop();
      file.complete((path: '/1', duration: null));

      expect(await playing, isTrue);
      expect(player.played, isEmpty);
      expect(coordinator.quizOwnsAudio, isFalse);
    });

    test('a tafsir about to get the audio', () async {
      file.complete((path: '/1', duration: null));
      reader.handOver = Completer();
      final playing = tafsir.play(1, 1);
      await pumpEventQueue();
      await tafsir.stop();
      reader.handOver!.complete();

      expect(await playing, isTrue);
      expect(player.played, isEmpty);
      expect(coordinator.quizOwnsAudio, isFalse);
    });

    test('a tafsir replaced by another verse', () async {
      final first = tafsir.play(1, 1);
      unawaited(tafsir.play(1, 2));
      await pumpEventQueue();
      file.complete((path: '/1', duration: null));
      await first;
      await pumpEventQueue();

      expect(player.played, ['/2']);
      await tafsir.stop();
    });

    test('a recitation about to get the audio', () async {
      reader.handOver = Completer();
      final playing = audio.playRecitation('113:2', 113, 2, 2);
      await pumpEventQueue();
      await audio.stop();
      reader.handOver!.complete();

      expect(await playing, isTrue);
      await pumpEventQueue();
      expect(player.played, isEmpty);
      expect(coordinator.quizOwnsAudio, isFalse);
    });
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
