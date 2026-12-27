import 'package:flutter/foundation.dart';
import 'package:quran/quran.dart' as quran;
import 'package:rxdart/rxdart.dart';
import 'package:wolof_quran/core/services/quiz_clip_player.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_sound.dart';
import 'package:wolof_quran/domain/repositories/quiz/surah_sound_repository.dart';

/// The audio of the imam. Every surah is on the phone, until [state] says
/// something else.
class FakeSurahSounds implements SurahSoundRepository {
  final BehaviorSubject<SurahSound?> _state = BehaviorSubject.seeded(null);
  final List<int> downloads = [];

  /// Surahs that are not on the phone.
  final Set<int> missing = {};

  set state(SurahSound? value) => _state.add(value);

  static SurahSoundReady ready(int surah) => SurahSoundReady({
    for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++)
      ayah: VerseSound(
        whole: '/whole/$surah-$ayah.mp3',
        wolof: '/wolof/$surah-$ayah.mp3',
      ),
  });

  @override
  double megabytes(int surah) => 1.4;

  @override
  Stream<SurahSound> watch(int surah) => _state.stream.map(
    (state) =>
        state ??
        (missing.contains(surah)
            ? const SurahSoundMissing(outdated: false)
            : ready(surah)),
  );

  @override
  Future<void> download(int surah) async => downloads.add(surah);
}

/// Plays nothing: a test says how far a clip is, and when it ends.
class FakeClipPlayer implements QuizClipPlayer {
  /// The files asked for, in order.
  final List<String> played = [];

  /// The files cannot be read.
  bool broken = false;

  final ValueNotifier<String?> _playing = ValueNotifier(null);
  final ValueNotifier<double> _heard = ValueNotifier(0);

  @override
  ValueListenable<String?> get playing => _playing;

  @override
  ValueListenable<double> get heard => _heard;

  set progress(double value) => _heard.value = value;

  @override
  Future<bool> play(String id, String path) async {
    played.add(path);
    if (broken) return false;
    _heard.value = 0;
    _playing.value = id;
    return true;
  }

  @override
  Future<void> stop([String? id]) async {
    if (id == null || _playing.value == id) _playing.value = null;
  }
}
