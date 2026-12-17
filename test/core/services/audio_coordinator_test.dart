import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/services/audio_coordinator.dart';

class FakeTafsir implements TafsirAudioPort {
  int revision = 1;
  bool playing = true;
  bool quizActive = false;
  Duration position = const Duration(seconds: 23);
  int pauses = 0;
  int resumes = 0;

  @override
  TafsirSnapshot capture() => TafsirSnapshot(
    revision: revision,
    audio: null,
    position: position,
    wasPlaying: playing,
  );

  @override
  bool matches(TafsirSnapshot snapshot) => revision == snapshot.revision;

  @override
  Future<void> pause() async {
    pauses++;
    playing = false;
  }

  @override
  Future<void> resume() async {
    resumes++;
    playing = true;
  }

  @override
  void setQuizAudioActive(bool active) => quizActive = active;
}

class FakeQuiz implements QuizAudioPort {
  int pauses = 0;
  int stops = 0;

  @override
  Future<void> pause() async => pauses++;

  @override
  Future<void> stop() async => stops++;
}

void main() {
  test(
    'quiz pauses tafsir and leaves it paused at the same position',
    () async {
      final tafsir = FakeTafsir();
      final quiz = FakeQuiz();
      final coordinator = AudioCoordinator(tafsir: tafsir, quiz: quiz);

      final lease = await coordinator.requestQuizAudio();
      expect(tafsir.pauses, 1);
      expect(tafsir.quizActive, true);
      expect(coordinator.currentOwner, AudioOwner.quiz);

      await lease.release();
      expect(tafsir.position, const Duration(seconds: 23));
      expect(tafsir.resumes, 0);
      expect(tafsir.quizActive, false);
      expect(quiz.stops, 1);
      await coordinator.dispose();
    },
  );

  test('two leases suspend once and resume only on explicit request', () async {
    final tafsir = FakeTafsir();
    final quiz = FakeQuiz();
    final coordinator = AudioCoordinator(tafsir: tafsir, quiz: quiz);
    final leases = await Future.wait([
      coordinator.requestQuizAudio(),
      coordinator.requestQuizAudio(),
    ]);

    expect(tafsir.pauses, 1);
    await leases.first.release();
    expect(quiz.stops, 0);
    await leases.last.release(resume: true);
    expect(tafsir.resumes, 1);
    expect(quiz.stops, 1);
    await coordinator.dispose();
  });

  test('does not resume a replaced tafsir session', () async {
    final tafsir = FakeTafsir();
    final coordinator = AudioCoordinator(tafsir: tafsir, quiz: FakeQuiz());
    final lease = await coordinator.requestQuizAudio();
    tafsir.revision++;
    await lease.release(resume: true);
    expect(tafsir.resumes, 0);
    await coordinator.dispose();
  });

  test('interruption pauses the quiz without resuming tafsir', () async {
    final tafsir = FakeTafsir();
    final quiz = FakeQuiz();
    final coordinator = AudioCoordinator(tafsir: tafsir, quiz: quiz);
    final lease = await coordinator.requestQuizAudio();
    await coordinator.pauseActiveAudio();
    expect(quiz.pauses, 1);
    expect(coordinator.currentOwner, AudioOwner.interrupted);
    expect(tafsir.resumes, 0);
    await lease.release();
    await coordinator.dispose();
  });
}
