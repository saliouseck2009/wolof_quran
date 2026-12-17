import 'dart:async';

import 'package:rxdart/rxdart.dart';

import 'audio_player_service.dart';

enum AudioOwner { tafsir, quiz, interrupted }

class TafsirSnapshot {
  const TafsirSnapshot({
    required this.revision,
    required this.audio,
    required this.position,
    required this.wasPlaying,
  });

  final int revision;
  final PlayingAudioInfo? audio;
  final Duration position;
  final bool wasPlaying;
}

abstract class TafsirAudioPort {
  TafsirSnapshot capture();
  bool matches(TafsirSnapshot snapshot);
  void setQuizAudioActive(bool active);
  Future<void> pause();
  Future<void> resume();
}

abstract class QuizAudioPort {
  Future<void> pause();
  Future<void> stop();
}

class AudioPlayerTafsirPort implements TafsirAudioPort {
  AudioPlayerTafsirPort(this.service);

  final AudioPlayerService service;

  @override
  TafsirSnapshot capture() => TafsirSnapshot(
    revision: service.playbackRevision,
    audio: service.currentPlayingAudio,
    position: service.currentPosition,
    wasPlaying: service.nativePlaying,
  );

  @override
  bool matches(TafsirSnapshot snapshot) =>
      service.playbackRevision == snapshot.revision &&
      service.currentPlayingAudio == snapshot.audio;

  @override
  void setQuizAudioActive(bool active) => service.quizAudioActive = active;

  @override
  Future<void> pause() => service.pause();

  @override
  Future<void> resume() => service.resume();
}

class QuizAudioLease {
  QuizAudioLease._(this._coordinator);

  final AudioCoordinator _coordinator;
  bool _released = false;

  Future<void> release({bool resume = false}) async {
    if (_released) return;
    _released = true;
    await _coordinator._release(resume: resume);
  }
}

class AudioCoordinator {
  AudioCoordinator({required this.tafsir, required this.quiz});

  final TafsirAudioPort tafsir;
  final QuizAudioPort quiz;
  final BehaviorSubject<AudioOwner> _owner = BehaviorSubject.seeded(
    AudioOwner.tafsir,
  );
  Future<void> _pending = Future.value();
  TafsirSnapshot? _snapshot;
  int _leases = 0;

  Stream<AudioOwner> get owner => _owner.stream;
  AudioOwner get currentOwner => _owner.value;
  bool get quizOwnsAudio => _leases > 0;

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<QuizAudioLease> requestQuizAudio() => _serialize(() async {
    if (_leases == 0) {
      final snapshot = tafsir.capture();
      if (snapshot.wasPlaying) await tafsir.pause();
      tafsir.setQuizAudioActive(true);
      _snapshot = snapshot;
      _owner.add(AudioOwner.quiz);
    }
    _leases++;
    return QuizAudioLease._(this);
  });

  Future<void> _release({required bool resume}) => _serialize(() async {
    if (_leases == 0) return;
    _leases--;
    if (_leases > 0) return;
    try {
      await quiz.stop();
    } finally {
      tafsir.setQuizAudioActive(false);
      final snapshot = _snapshot;
      _snapshot = null;
      _owner.add(AudioOwner.tafsir);
      if (resume && snapshot != null && tafsir.matches(snapshot)) {
        await tafsir.resume();
      }
    }
  });

  Future<void> pauseActiveAudio() => _serialize(() async {
    if (_leases > 0) {
      await quiz.pause();
      _owner.add(AudioOwner.interrupted);
    } else {
      await tafsir.pause();
    }
  });

  Future<void> dispose() async {
    await _pending;
    await _owner.close();
  }
}
