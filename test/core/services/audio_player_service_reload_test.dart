import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';

import '../../support/fake_audio_platform.dart';

const _reciter = 'imamsarr';

String _name(int surah, int ayah) =>
    '${'$surah'.padLeft(3, '0')}-${'$ayah'.padLeft(3, '0')}.mp3';

/// Surahs of five verses, with an introduction in the whole files only.
List<AyahAudio> _audios(int surah, {required bool wolofOnly}) => [
  for (var ayah = wolofOnly ? 1 : 0; ayah <= 5; ayah++)
    AyahAudio(
      surahNumber: surah,
      ayahNumber: ayah,
      reciterId: _reciter,
      localPath: wolofOnly
          ? '/tmp/wolof_only/$_reciter/${_name(surah, ayah)}'
          : '/documents/$_reciter/${_name(surah, ayah)}',
      duration: Duration(seconds: wolofOnly ? 4 : 10),
    ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final phone = FakeAudioPlatform();
  final service = AudioPlayerService();

  Future<List<AyahAudio>> wolof(String reciterId, int surah) async =>
      _audios(surah, wolofOnly: true);
  Future<List<AyahAudio>> whole(String reciterId, int surah) async =>
      _audios(surah, wolofOnly: false);

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await service.initialize();
    await service.stop();
    await service.setPlaybackMode(PlaybackMode.off);
    phone.loads.clear();
  });

  Future<void> playSurah(int surah, {bool wolofOnly = false}) async {
    final audios = _audios(surah, wolofOnly: wolofOnly);
    unawaited(
      service.playSurahPlaylist(
        filePaths: [for (final audio in audios) audio.localPath],
        ayahDurations: [for (final audio in audios) audio.duration],
        surahNumber: surah,
        reciterId: _reciter,
      ),
    );
    await pumpEventQueue();
  }

  Future<void> goTo(int index) async {
    await phone.goTo(index);
    await pumpEventQueue();
  }

  (int, int?, bool) heard() {
    final audio = service.currentPlayingAudio!;
    return (audio.surahNumber, audio.verseNumber, audio.wolofOnly);
  }

  test('the introduction does not shift the verse being heard', () async {
    await playSurah(36);
    expect(heard(), (36, 0, false));
    await goTo(3);
    expect(heard(), (36, 3, false));

    await playSurah(36, wolofOnly: true);
    expect(heard(), (36, 1, true));
    await goTo(2);
    expect(heard(), (36, 3, true));
  });

  test('a surah queued after another has its own introduction', () async {
    await playSurah(36);
    final next = _audios(37, wolofOnly: false);
    await service.appendSurahToQueue(
      filePaths: [for (final audio in next) audio.localPath],
      surahNumber: 37,
      reciterId: _reciter,
    );
    await goTo(6 + 2);
    expect(heard(), (37, 2, false));
  });

  test('the current verse starts again with the other files', () async {
    await playSurah(36);
    await goTo(3);

    await service.reloadFiles(wolof);
    expect(phone.loads.last.files, [
      for (final audio in _audios(36, wolofOnly: true)) audio.localPath,
    ]);
    expect(phone.loads.last.index, 2);
    expect(heard(), (36, 3, true));
    expect(service.nativePlaying, isTrue);
    expect(service.currentSurahGlobalDuration, const Duration(seconds: 20));
    expect(
      service.currentSurahGlobalPosition.inMilliseconds,
      closeTo(8000, 900),
    );

    await service.reloadFiles(whole);
    expect(phone.loads.last.index, 3);
    expect(heard(), (36, 3, false));
  });

  test('from the introduction, the Wolof begins at verse 1', () async {
    await playSurah(36);
    await service.reloadFiles(wolof);
    expect(phone.loads.last.index, 0);
    expect(heard(), (36, 1, true));
  });

  test('a paused verse stays paused', () async {
    await playSurah(36);
    await goTo(2);
    await service.pause();

    await service.reloadFiles(wolof);
    await pumpEventQueue();
    expect(heard(), (36, 2, true));
    expect(service.nativePlaying, isFalse);
    expect(phone.playing, isFalse);
  });

  test('the queue keeps the surahs that come next', () async {
    await playSurah(36);
    for (final surah in [37, 38]) {
      final next = _audios(surah, wolofOnly: false);
      await service.appendSurahToQueue(
        filePaths: [for (final audio in next) audio.localPath],
        surahNumber: surah,
        reciterId: _reciter,
      );
      // One surah ahead at a time, as in the app.
      await goTo((surah - 36) * 6 - 1);
      if (surah == 37) await goTo(6 + 4);
    }
    expect(heard(), (37, 5, false));

    await service.reloadFiles(wolof);
    expect(phone.loads.last.files, [
      for (final surah in [37, 38])
        for (final audio in _audios(surah, wolofOnly: true)) audio.localPath,
    ]);
    expect(phone.loads.last.index, 4);
    expect(heard(), (37, 5, true));
    await goTo(5);
    expect(heard(), (38, 1, true));
  });

  test('a range keeps its verses, over several surahs', () async {
    List<AyahAudio> part(int surah, int first, int last) => [
      for (final audio in _audios(surah, wolofOnly: false))
        if (audio.ayahNumber >= first && audio.ayahNumber <= last) audio,
    ];
    unawaited(
      service.playAyahRange(
        reciterId: _reciter,
        segments: [
          for (final (surah, first, last) in [(2, 4, 5), (3, 1, 2)])
            AyahRangeSegment(
              surahNumber: surah,
              firstAyahNumber: first,
              filePaths: [
                for (final audio in part(surah, first, last)) audio.localPath,
              ],
            ),
        ],
      ),
    );
    await pumpEventQueue();
    await goTo(3);
    expect(heard(), (3, 2, false));

    await service.reloadFiles(wolof);
    expect(phone.loads.last.files, [
      for (final (surah, ayah) in [(2, 4), (2, 5), (3, 1), (3, 2)])
        '/tmp/wolof_only/$_reciter/${_name(surah, ayah)}',
    ]);
    expect(phone.loads.last.index, 3);
    expect(heard(), (3, 2, true));
    expect(service.isPlayingRange, isTrue);
  });

  test('a verse played alone follows too', () async {
    unawaited(
      service.playAyah(
        filePath: _audios(36, wolofOnly: false)[4].localPath,
        surahNumber: 36,
        ayahNumber: 4,
        reciterId: _reciter,
      ),
    );
    await pumpEventQueue();

    await service.reloadFiles(wolof);
    expect(phone.loads.last.files, [
      '/tmp/wolof_only/$_reciter/${_name(36, 4)}',
    ]);
    expect(heard(), (36, 4, true));
    expect(service.nativePlaying, isTrue);
  });

  test('the last of two quick choices wins', () async {
    await playSurah(36);
    final slow = Completer<void>();
    final first = service.reloadFiles((reciterId, surah) async {
      await slow.future;
      return _audios(surah, wolofOnly: true);
    });
    await service.reloadFiles(whole);
    slow.complete();
    await first;
    expect(heard().$3, isFalse);
    expect(phone.loads.last.files.first, contains('/documents/'));
  });

  test('nothing starts again when the player was closed meanwhile', () async {
    await playSurah(36);
    phone.loads.clear();
    await service.reloadFiles((reciterId, surah) async {
      await service.stop();
      return _audios(surah, wolofOnly: true);
    });
    expect(phone.loads, isEmpty);
    expect(service.currentPlayingAudio, isNull);
  });

  test('without any audio, nothing happens', () async {
    await service.reloadFiles(wolof);
    expect(phone.loads, isEmpty);
  });
}
