import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rxdart/rxdart.dart';
import 'package:wolof_quran/core/services/audio_download_queue_service.dart';
import 'package:wolof_quran/data/datasources/audio_data_source.dart';
import 'package:wolof_quran/data/datasources/wolof_only_audio_data_source.dart';
import 'package:wolof_quran/data/repositories/quiz/surah_sound_repository_impl.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';
import 'package:wolof_quran/domain/entities/queued_audio_download_task.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_sound.dart';

class _Files implements AudioDataSource {
  List<int> ayahs = [];
  void Function(String reciterId)? onRead;

  @override
  Future<List<AyahAudio>> getAyahAudios(String reciterId, int surah) async {
    onRead?.call(reciterId);
    return [for (final ayah in ayahs) _audio(ayah, '/whole/$ayah.mp3')];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AyahAudio _audio(int ayah, String path) => AyahAudio(
  surahNumber: 112,
  ayahNumber: ayah,
  reciterId: 'imamsarr',
  localPath: path,
);

class _Wolof implements WolofOnlyAudioDataSource {
  Set<int> uncut = {};
  bool full = false;

  @override
  Future<List<AyahAudio>> wolofOnly(List<AyahAudio> whole) async {
    if (full) throw const FileSystemException('No space left on device');
    return [
      for (final audio in whole)
        uncut.contains(audio.ayahNumber)
            ? audio
            : _audio(audio.ayahNumber, '/wolof/${audio.ayahNumber}.mp3'),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Queue implements AudioDownloadQueueService {
  final subject = BehaviorSubject<List<QueuedAudioDownloadTask>>.seeded([]);
  final log = <String>[];
  bool downloaded = false;

  @override
  Stream<List<QueuedAudioDownloadTask>> get tasks => subject.stream;

  @override
  Future<EnqueueAudioDownloadResult> enqueue(
    String reciterId,
    int surah, {
    List<String>? archives,
  }) async {
    log.add('new $reciterId $surah');
    return downloaded
        ? EnqueueAudioDownloadResult.alreadyDownloaded
        : EnqueueAudioDownloadResult.enqueued;
  }

  @override
  Future<void> enqueueUpdates(
    String reciterId,
    Iterable<int> surahNumbers, {
    required bool mobileDataAllowed,
  }) async =>
      log.add('again $reciterId ${surahNumbers.toList()} $mobileDataAllowed');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

QueuedAudioDownloadTask _task(
  QueuedAudioDownloadStatus status, {
  double progress = 0,
  int surah = 112,
}) => QueuedAudioDownloadTask(
  reciterId: 'imamsarr',
  surahNumber: surah,
  status: status,
  progress: progress,
  attemptCount: 0,
  error: null,
  createdAt: DateTime(2027),
  updatedAt: DateTime(2027),
);

void main() {
  late _Files files;
  late _Wolof wolof;
  late _Queue queue;
  late SurahSoundRepositoryImpl sounds;

  setUp(() {
    files = _Files();
    wolof = _Wolof();
    queue = _Queue();
    sounds = SurahSoundRepositoryImpl(files, wolof, queue);
  });

  Future<SurahSound> now() => sounds.watch(112).first;

  test('from missing to ready, through the download', () async {
    final seen = <SurahSound>[];
    final watch = sounds.watch(112).listen(seen.add);
    await pumpEventQueue();
    for (final tasks in [
      [_task(QueuedAudioDownloadStatus.downloading, surah: 2, progress: 0.9)],
      [_task(QueuedAudioDownloadStatus.queued)],
      [_task(QueuedAudioDownloadStatus.downloading, progress: 0.4)],
    ]) {
      queue.subject.add(tasks);
      await pumpEventQueue();
    }
    files.ayahs = [0, 1, 2, 3, 4];
    queue.subject.add([]);
    await pumpEventQueue();
    await watch.cancel();
    expect(seen, [
      const SurahSoundMissing(outdated: false),
      const SurahSoundLoading(0),
      const SurahSoundLoading(0.4),
      SurahSoundReady({
        // Without the introduction of the surah.
        for (var ayah = 1; ayah <= 4; ayah++)
          ayah: VerseSound(
            whole: '/whole/$ayah.mp3',
            wolof: '/wolof/$ayah.mp3',
          ),
      }),
    ]);
  });

  test(
    'files that are not those that were cut are to download again',
    () async {
      files.ayahs = [1, 2, 3, 4];
      wolof.uncut = {3};
      expect(await now(), const SurahSoundMissing(outdated: true));
      wolof.uncut = {};
      files.ayahs = [1, 2, 4];
      expect(await now(), const SurahSoundMissing(outdated: true));
    },
  );

  test('a download that failed, a phone without room', () async {
    queue.subject.add([_task(QueuedAudioDownloadStatus.failed)]);
    expect(await now(), const SurahSoundFailed());
    queue.subject.add([]);
    files.ayahs = [1, 2, 3, 4];
    wolof.full = true;
    expect(await now(), const SurahSoundUnprepared());
  });

  test('downloads, over the files already there when needed', () async {
    await sounds.download(112);
    expect(queue.log, ['new imamsarr 112']);
    queue
      ..log.clear()
      ..downloaded = true;
    await sounds.download(112);
    expect(queue.log, ['new imamsarr 112', 'again imamsarr [112] true']);
  });

  test('someone who only has the Wolof of the imam', () async {
    final asked = <String>[];
    sounds = SurahSoundRepositoryImpl(
      files..onRead = asked.add,
      wolof,
      queue,
      imamId: () async => 'wolof-imamsarr',
      wolofBytes: (surah) => surah == 112 ? 250000 : null,
    );
    expect(await now(), const SurahSoundMissing(outdated: false));
    expect(sounds.megabytes(112), 0.25);
    files.ayahs = [1, 2, 3, 4];
    expect(
      await now(),
      SurahSoundReady({
        for (var ayah = 1; ayah <= 4; ayah++)
          ayah: VerseSound(whole: null, wolof: '/whole/$ayah.mp3'),
      }),
    );
    await sounds.download(112);
    expect(queue.log, ['new wolof-imamsarr 112']);
    expect(asked.toSet(), {'wolof-imamsarr'});
  });

  test('knows the size of the 114 surahs', () {
    expect(sounds.megabytes(1), 1.1);
    expect(sounds.megabytes(67), 6.4);
    expect(sounds.megabytes(114), 0.5);
    for (var surah = 1; surah <= 114; surah++) {
      expect(sounds.megabytes(surah), greaterThan(0.1));
    }
  });
}
