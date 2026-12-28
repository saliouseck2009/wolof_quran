import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';

import '../../support/fake_audio_platform.dart';

const _reciter = 'basfar';

String _path(int surah, int ayah) =>
    '/documents/$_reciter/${'$surah'.padLeft(3, '0')}-'
    '${'$ayah'.padLeft(3, '0')}.mp3';

List<AyahAudio> _verses(int surah, int last, {int first = 1}) => [
  for (var ayah = first; ayah <= last; ayah++)
    AyahAudio(
      surahNumber: surah,
      ayahNumber: ayah,
      reciterId: _reciter,
      localPath: _path(surah, ayah),
      duration: const Duration(seconds: 10),
    ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final phone = FakeAudioPlatform();
  final service = AudioPlayerService();
  final completed = <int>[];
  final needed = <int>[];
  var surahsEnded = 0;
  late StreamSubscription<Object?> verses;
  late StreamSubscription<Object?> ends;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    phone
      ..advancesAfterEnd = true
      ..startsAt = const Duration(seconds: 2)
      ..slow = null;
    await service.initialize();
    await service.stop();
    await service.setPlaybackMode(PlaybackMode.off);
    completed.clear();
    needed.clear();
    surahsEnded = 0;
    phone
      ..playing = false
      ..loads.clear();
    verses = service.verseCompleted.listen((e) => completed.add(e.ayah));
    ends = service.playbackCompleted.listen((_) => surahsEnded++);
  });

  tearDown(() async {
    await verses.cancel();
    await ends.cancel();
  });

  Future<int> play(
    List<int> ready, {
    int surah = 2,
    int last = 286,
    int first = 1,
    int? startAyah,
  }) async {
    final ticket = await service.playArrivingSurah(
      verses: _verses(surah, last, first: first),
      ready: ready,
      startAyah: startAyah ?? first,
      onNeeded: needed.add,
    );
    await pumpEventQueue();
    return ticket;
  }

  Future<void> arrive(int ticket, int ayah) async {
    service.verseArrived(ticket, ayah);
    await pumpEventQueue();
  }

  Future<void> finish() async {
    await phone.finish();
    await pumpEventQueue();
  }

  int? shown() => service.currentPlayingAudio?.verseNumber;

  for (final android in [true, false]) {
    group(android ? 'on Android' : 'on an iPhone', () {
      setUp(() => phone.advancesAfterEnd = android);

      Future<int> verse3EndsWithout4() async {
        final ticket = await play([1, 2, 3]);
        await finish();
        await finish();
        expect(shown(), 3);
        await finish();
        return ticket;
      }

      test(
        'verse 3 ends, 4 is missing: it counts once and 4 follows',
        () async {
          final ticket = await verse3EndsWithout4();
          expect(completed, [1, 2, 3]);
          expect(needed, [4]);
          expect(surahsEnded, 0);
          expect(service.currentPlayerState, AudioPlayerState.loading);
          expect(service.isWaitingForVerse, isTrue);
          expect(shown(), 4);

          await arrive(ticket, 4);
          expect(completed, [1, 2, 3]);
          expect(phone.heard, _path(2, 4));
          expect(phone.playing, isTrue);
          expect(service.currentPlayerState, AudioPlayerState.playing);
          expect(shown(), 4);

          await finish();
          expect(completed, [1, 2, 3, 4]);
          expect(needed, [4, 5]);
          expect(surahsEnded, 0);
        },
      );

      test('paused meanwhile: 4 comes and does not start', () async {
        final ticket = await verse3EndsWithout4();
        await service.pause();
        expect(service.currentPlayerState, AudioPlayerState.paused);
        expect(service.nativePlaying, isFalse);

        await arrive(ticket, 4);
        expect(phone.heard, _path(2, 4));
        expect(phone.playing, isFalse);
        expect(service.currentPlayerState, AudioPlayerState.paused);
        expect(completed, [1, 2, 3]);

        unawaited(service.resume());
        await pumpEventQueue();
        expect(phone.playing, isTrue);
        expect(completed, [1, 2, 3]);
      });

      test('paused, then played again before 4 comes', () async {
        final ticket = await verse3EndsWithout4();
        await service.pause();
        await service.resume();
        expect(service.currentPlayerState, AudioPlayerState.loading);
        await arrive(ticket, 4);
        expect(phone.heard, _path(2, 4));
        expect(phone.playing, isTrue);
      });

      test('verse 200 asked for meanwhile: 4 does not bring it back', () async {
        final ticket = await verse3EndsWithout4();
        expect(await service.playFromAyah(surah: 2, ayah: 200), isTrue);
        await pumpEventQueue();
        expect(needed, [4, 200]);
        expect(shown(), 200);
        expect(phone.playing, isFalse);

        await arrive(ticket, 4);
        expect(shown(), 200);
        expect(phone.playing, isFalse);
        expect(service.currentPlayerState, AudioPlayerState.loading);

        await arrive(ticket, 201);
        await arrive(ticket, 200);
        expect(phone.loads.last.files, [_path(2, 200), _path(2, 201)]);
        expect(phone.playing, isTrue);
        expect(shown(), 200);
        await finish();
        expect(shown(), 201);
        expect(completed, [1, 2, 3, 200]);
      });

      test('verse 3 heard again counts again', () async {
        final ticket = await verse3EndsWithout4();
        await service.skipToPrevious();
        await pumpEventQueue();
        expect(phone.heard, _path(2, 3));
        await finish();
        expect(completed, [1, 2, 3, 3]);
        await arrive(ticket, 4);
        expect(completed, [1, 2, 3, 3]);
        expect(phone.heard, _path(2, 4));
      });

      test('the last verse ends the surah, once', () async {
        final ticket = await play([1, 2], surah: 108, last: 3);
        await finish();
        await finish();
        expect(surahsEnded, 0);
        await arrive(ticket, 3);
        await finish();
        expect(completed, [1, 2, 3]);
        expect(surahsEnded, 1);
        expect(service.currentPlayingAudio, isNull);
      });
    });
  }

  test('nothing there yet: the former sound stops, then verse 1', () async {
    unawaited(
      service.playSurahPlaylist(
        filePaths: [_path(36, 1)],
        surahNumber: 36,
        reciterId: _reciter,
      ),
    );
    await pumpEventQueue();
    expect(phone.playing, isTrue);

    final ticket = await play([]);
    expect(phone.playing, isFalse);
    expect(needed, [1]);
    expect(service.currentPlayerState, AudioPlayerState.loading);
    expect((service.currentPlayingAudio!.surahNumber, shown()), (2, 1));

    await arrive(ticket, 1);
    expect(phone.files, [_path(2, 1)]);
    expect(phone.playing, isTrue);
    expect(completed, isEmpty);
  });

  test('leaving a surah counts no verse of the next one', () async {
    for (final surah in [36, 37]) {
      unawaited(
        service.playSurahPlaylist(
          filePaths: [for (var a = 1; a <= 9; a++) _path(surah, a)],
          surahNumber: surah,
          reciterId: _reciter,
        ),
      );
      await pumpEventQueue();
      if (surah == 36) await service.playFromAyah(surah: 36, ayah: 6);
      await pumpEventQueue();
    }
    expect((service.currentPlayingAudio!.surahNumber, shown()), (37, 1));
    expect(completed, isEmpty);
    await finish();
    expect(completed, [1]);
  });

  test('verses that come in disorder are heard in order', () async {
    final ticket = await play([1]);
    await arrive(ticket, 3);
    await arrive(ticket, 4);
    expect(phone.files, [_path(2, 1)]);
    await arrive(ticket, 2);
    expect(phone.files, [for (var a = 1; a <= 4; a++) _path(2, a)]);
    await arrive(ticket, 2);
    expect(phone.files, hasLength(4));
  });

  test('the player is not disturbed for each verse', () async {
    final ticket = await play([1]);
    for (var ayah = 2; ayah <= 40; ayah++) {
      await arrive(ticket, ayah);
    }
    expect(phone.files, hasLength(6));
    await finish();
    expect(phone.files, hasLength(40));
    expect(shown(), 2);
    expect(needed, isEmpty);
  });

  test('nothing is added between two verses', () async {
    phone.startsAt = Duration.zero;
    final ticket = await play([1, 2]);
    await finish();
    await arrive(ticket, 3);
    expect(phone.files, hasLength(2));
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(phone.files, hasLength(3));

    // Nor right before the end.
    phone.startsAt = const Duration(milliseconds: 9800);
    await finish();
    await arrive(ticket, 4);
    expect(phone.files, hasLength(3));
    await finish();
    expect(phone.heard, _path(2, 4));
    expect(completed, [1, 2, 3]);
  });

  test('a surah is not queued between two verses either', () async {
    phone.startsAt = Duration.zero;
    await play([1, 2, 3], surah: 108, last: 3);
    final queued = service.appendSurahToQueue(
      filePaths: [_path(109, 1)],
      surahNumber: 109,
      reciterId: _reciter,
    );
    await pumpEventQueue();
    expect(phone.files, hasLength(3));
    expect(await queued, isTrue);
    expect(phone.files, hasLength(4));
  });

  test('the introduction comes first and counts as one', () async {
    final ticket = await play([0, 1], surah: 36, last: 83, first: 0);
    expect(shown(), 0);
    await finish();
    await finish();
    expect(completed, [0, 1]);
    expect(needed, [2]);
    await arrive(ticket, 2);
    expect(phone.heard, _path(36, 2));
    expect(shown(), 2);
  });

  test('two playbacks asked for together: the last one wins', () async {
    final first = service.playArrivingSurah(
      verses: _verses(2, 286),
      ready: [1],
      startAyah: 1,
      onNeeded: needed.add,
    );
    final second = service.playArrivingSurah(
      verses: _verses(36, 83),
      ready: [],
      startAyah: 1,
      onNeeded: needed.add,
    );
    final tickets = [await first, await second];
    await pumpEventQueue();
    expect(service.currentPlayingAudio!.surahNumber, 36);

    await arrive(tickets.first, 1);
    expect(service.isWaitingForVerse, isTrue);
    expect(phone.playing, isFalse);
    await arrive(tickets.last, 1);
    expect(phone.files, [_path(36, 1)]);
    expect(phone.playing, isTrue);
  });

  test('stopped, nothing that comes starts it again', () async {
    final ticket = await play([1]);
    await service.stop();
    phone.loads.clear();
    await arrive(ticket, 2);
    expect(phone.loads, isEmpty);
    expect(service.currentPlayingAudio, isNull);
    expect(service.currentPlayerState, AudioPlayerState.stopped);
  });

  test('a jump during a slow load: the last one wins', () async {
    final ticket = await play([1, 100, 200]);
    final load = Completer<void>();
    phone.slow = () => load.future;
    unawaited(service.playFromAyah(surah: 2, ayah: 100));
    await pumpEventQueue();
    unawaited(service.playFromAyah(surah: 2, ayah: 200));
    await pumpEventQueue();
    load.complete();
    await pumpEventQueue();
    expect(phone.files, [_path(2, 200)]);
    expect(shown(), 200);
    expect(phone.playing, isTrue);
    await arrive(ticket, 201);
    expect(phone.files, [_path(2, 200), _path(2, 201)]);
  });

  test('paused during a slow load: it stays silent', () async {
    await play([1, 100]);
    final load = Completer<void>();
    phone.slow = () => load.future;
    unawaited(service.playFromAyah(surah: 2, ayah: 100));
    await pumpEventQueue();
    unawaited(service.pause());
    await pumpEventQueue();
    load.complete();
    await pumpEventQueue();
    expect(shown(), 100);
    expect(phone.playing, isFalse);
    expect(service.currentPlayerState, AudioPlayerState.paused);
  });

  test('back before the jump, the former verses are loaded again', () async {
    await play([1, 2, 200]);
    await service.playFromAyah(surah: 2, ayah: 200);
    await pumpEventQueue();
    await service.playFromAyah(surah: 2, ayah: 1);
    await pumpEventQueue();
    expect(phone.files, [_path(2, 1), _path(2, 2)]);
    expect(shown(), 1);
    expect(phone.playing, isTrue);
  });

  test('the bar follows the whole surah after a jump', () async {
    await play([1, 200]);
    expect(service.currentSurahGlobalDuration, const Duration(seconds: 2860));
    await service.seekWithinSurah(const Duration(seconds: 1994));
    await pumpEventQueue();
    expect(shown(), 200);
    expect(phone.files, [_path(2, 200)]);
    await service.seekWithinSurah(const Duration(seconds: 2505));
    await pumpEventQueue();
    expect(shown(), 251);
    expect(service.currentSurahGlobalPosition, const Duration(seconds: 2505));
  });

  test('without all the lengths, the whole one is not told', () async {
    final verses = [
      for (final verse in _verses(108, 3))
        AyahAudio(
          surahNumber: 108,
          ayahNumber: verse.ayahNumber,
          reciterId: _reciter,
          localPath: verse.localPath,
        ),
    ];
    final ticket = await service.playArrivingSurah(
      verses: verses,
      ready: [1],
      startAyah: 1,
      onNeeded: needed.add,
    );
    await pumpEventQueue();
    expect(service.currentSurahGlobalDuration, isNull);
    // How long verse 1 lasts is not known: nor is where the surah stands.
    service.verseArrived(ticket, 3, duration: const Duration(seconds: 5));
    await service.playFromAyah(surah: 108, ayah: 3);
    await pumpEventQueue();
    expect(service.currentSurahGlobalPosition, Duration.zero);
    for (final ayah in [1, 2, 3]) {
      service.verseArrived(ticket, ayah, duration: const Duration(seconds: 5));
    }
    await pumpEventQueue();
    expect(service.currentSurahGlobalDuration, isNotNull);
  });

  test(
    'the length of the former surah is not counted in the next one',
    () async {
      Duration lasts(String file) =>
          Duration(seconds: file.contains('/002-') ? 80 : 5);
      phone.lasts = lasts;
      addTearDown(() => phone.lasts = (_) => const Duration(seconds: 10));
      await play([1, 2, 3], last: 3);
      expect(phone.heard, _path(2, 1));

      // Nobody knows yet how long the verses of 108 last.
      final ticket = await service.playArrivingSurah(
        verses: [
          for (final verse in _verses(108, 3))
            AyahAudio(
              surahNumber: verse.surahNumber,
              ayahNumber: verse.ayahNumber,
              reciterId: verse.reciterId,
              localPath: verse.localPath,
            ),
        ],
        ready: const [],
        startAyah: 1,
        onNeeded: needed.add,
      );
      await pumpEventQueue();
      expect(service.currentSurahGlobalDuration, isNull);
      for (final ayah in [1, 2, 3]) {
        service.verseArrived(
          ticket,
          ayah,
          duration: const Duration(seconds: 5),
        );
        await pumpEventQueue();
      }
      expect(phone.heard, _path(108, 1));
      expect(service.currentSurahGlobalDuration, const Duration(seconds: 15));
      await finish();
      expect(service.currentSurahGlobalPosition.inSeconds, 7);
    },
  );

  test('another surah is queued only behind a whole one', () async {
    Future<bool> queue() => service.appendSurahToQueue(
      filePaths: [_path(109, 1)],
      surahNumber: 109,
      reciterId: _reciter,
    );
    final ticket = await play([1, 2], surah: 108, last: 3);
    expect(await queue(), isFalse);
    await arrive(ticket, 3);
    expect(await queue(), isTrue);
    for (var i = 0; i < 3; i++) {
      await finish();
    }
    expect(service.currentPlayingAudio!.surahNumber, 109);
    expect(shown(), 1);
    expect(completed, [1, 2, 3]);
  });

  test('repeating the surah goes back to its first verse', () async {
    await service.setPlaybackMode(PlaybackMode.repeatOne);
    final ticket = await play([2, 3], surah: 108, last: 3, startAyah: 2);
    await finish();
    await finish();
    expect(completed, [2, 3]);
    expect(needed, [1]);
    expect(shown(), 1);
    await arrive(ticket, 1);
    expect(phone.files, [for (var a = 1; a <= 3; a++) _path(108, a)]);
    expect(phone.playing, isTrue);
  });

  test('a file that cannot be read is told', () async {
    await play([1]);
    phone.slow = () async => throw StateError('unreadable');
    await service.playFromAyah(surah: 2, ayah: 1);
    unawaited(service.playFromAyah(surah: 2, ayah: 100));
    await pumpEventQueue();
    service.verseArrived(service.playbackRevision, 100);
    await pumpEventQueue();
    expect(service.currentPlayerState, AudioPlayerState.error);
  });
}
