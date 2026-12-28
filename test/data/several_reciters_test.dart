import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wolof_quran/core/services/audio_download_queue_service.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/core/services/verse_completion.dart';
import 'package:wolof_quran/data/datasources/audio_catalog_data_source.dart';
import 'package:wolof_quran/data/datasources/audio_local_data_source.dart';
import 'package:wolof_quran/data/datasources/database_helper.dart';
import 'package:wolof_quran/data/datasources/joined_audio_data_source.dart';
import 'package:wolof_quran/data/datasources/reciter_local_data_source.dart';
import 'package:wolof_quran/data/models/audio_catalog_json.dart';
import 'package:wolof_quran/data/repositories/audio_repository_impl.dart';
import 'package:wolof_quran/data/repositories/corrected_audio_repository_impl.dart';
import 'package:wolof_quran/data/repositories/download_queue_repository_impl.dart';
import 'package:wolof_quran/data/repositories/download_repository_impl.dart';
import 'package:wolof_quran/data/repositories/heard_surahs_repository.dart';
import 'package:wolof_quran/domain/entities/audio_catalog.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/entities/queued_audio_download_task.dart';
import 'package:wolof_quran/domain/repositories/audio_repository.dart';
import 'package:wolof_quran/domain/usecases/download_surah_audio_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_ayah_audios_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_surah_audio_status_usecase.dart';
import 'package:wolof_quran/presentation/cubits/audio_management_cubit.dart';
import 'package:wolof_quran/service_locator.dart';

import '../support/fake_mp3.dart';

const _releases = 'https://github.com/saliouseck2009/quran/releases/download';

/// A verse as `preparer.py` makes them: 64 kbit/s, without any header.
Uint8List _verse(int frames, {int seed = 1}) => Uint8List.sublistView(
  fakeMp3(frames: frames, borrowed: 0, seed: seed),
  fakeMp3FrameSize,
);

/// 100 frames of the recitation last 2.6 s, 50 of the Wolof 1.3 s.
Uint8List _zip(int surah, {required int frames, int seed = 1, int first = 1}) {
  final archive = Archive();
  for (var ayah = first; ayah <= quran.getVerseCount(surah); ayah++) {
    final name = [surah, ayah].map((n) => '$n'.padLeft(3, '0')).join('-');
    final bytes = _verse(frames, seed: seed + ayah);
    archive.addFile(ArchiveFile('$name.mp3', bytes.length, bytes));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

/// GitHub: answers with the archives of [online], keeps a download waiting
/// while its voice is in [held], and fails for the voices of [broken].
class _Host implements HttpClientAdapter {
  final Map<String, Uint8List> online = {};
  final List<String> requests = [];
  final Map<String, Completer<void>> held = {};
  final Set<String> broken = {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.pathSegments;
    final voice = path[path.length - 2];
    final key = '$voice/${path.last}';
    requests.add(key);
    await held[voice]?.future;
    final archive = online[key];
    if (broken.contains(voice) || archive == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return ResponseBody.fromBytes(archive, 200);
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> _voice(
  String id, {
  String content = 'arabic',
  int version = 1,
  Map<int, int> versions = const {},
  Object? allowVideoExport,
  String? baseUrl,
}) => {
  'id': id,
  'name': 'Voice $id',
  'arabicName': 'x',
  'content': content,
  'allowVideoExport': ?allowVideoExport,
  'baseUrl': baseUrl ?? '$_releases/$id',
  'surahs': {
    for (final surah in const [1, 67, 108, 112, 113, 114])
      '$surah': {'bytes': 7000000, 'version': versions[surah] ?? version},
  },
};

final _wolof = _voice(wolofArchiveId, content: 'wolof');

/// The app from its launch to its end, over the files and the database of
/// [root], which outlive it.
class _App {
  _App(Directory root, this.host) {
    final dio = Dio()..httpClientAdapter = host;
    reciters = ReciterLocalDataSource(
      catalog: catalog,
      isOpen: () => isOpen,
      defaultReciter: () => offered,
      hasFiles: (id) async =>
          (await archives.getDownloadedSurahs(id)).isNotEmpty,
    );
    files = AudioLocalDataSource(
      dio,
      catalog: catalog,
      isInUse: (reciter, surah) => inPlayer.contains((reciter, surah)),
      areVoicesClosed: () => !isOpen,
      isWolofOffered: reciters.isSeparate,
    );
    audio = AudioRepositoryImpl(
      files,
      reciters: reciters,
      joinedDataSource: JoinedAudioDataSource(
        isInUse: (reciter, surah) => inPlayer.contains((reciter, surah)),
      ),
      receivedVersion: files.receivedVersion,
      wolofReleaser: files.releaseWolof,
    );
    archives = DownloadRepositoryImpl(DatabaseHelper());
    downloads = HeardSurahsRepository(
      archives,
      reciters.modeOf,
      isWolofKeptAlone: files.isWolofKeptAlone,
    );
    queue = AudioDownloadQueueService(
      queueRepository: DownloadQueueRepositoryImpl(DatabaseHelper()),
      audioRepository: audio,
      downloadRepository: archives,
      archivesOf: (id) async => (await catalog.load()).archivesToDownload(
        id,
        await reciters.modeOf(id),
      ),
      onWolofAlone: files.keepWolofAlone,
    );
    corrections = CorrectedAudioRepositoryImpl(
      archives,
      files,
      catalog: catalog,
      archivesOf: archivesOf,
      isClosed: files.isClosed,
    );
  }

  final _Host host;

  /// The remote switch, and the reciter of the config.
  bool isOpen = true;
  ({String id, AudioMode? mode})? offered;
  final Set<(String, int)> inPlayer = {};
  final catalog = AudioCatalogDataSource();
  late final ReciterLocalDataSource reciters;
  late final AudioLocalDataSource files;
  late final AudioRepositoryImpl audio;
  late final DownloadRepositoryImpl archives;
  late final HeardSurahsRepository downloads;
  late final AudioDownloadQueueService queue;
  late final CorrectedAudioRepositoryImpl corrections;

  Future<List<String>> archivesOf(String id) async =>
      archivesFor(id, await reciters.modeOf(id));

  Future<List<String>> waiting() async => [
    for (final task in await DownloadQueueRepositoryImpl(
      DatabaseHelper(),
    ).getAllTasks())
      '${task.reciterId}/${task.surahNumber} ${task.status.name}',
  ];

  /// Until the queue has nothing left but failures.
  Future<void> settled() async {
    for (var i = 0; i < 500; i++) {
      final tasks = await waiting();
      if (tasks.every((task) => task.endsWith('failed'))) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('The queue never ends: ${await waiting()}');
  }

  Future<void> until(bool Function() condition) async {
    for (var i = 0; i < 500 && !condition(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(condition(), isTrue);
  }

  Future<void> download(String reciterId, int surah) async {
    await queue.enqueue(reciterId, surah);
    await settled();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory root;
  late _Host host;
  late _App app;

  Future<void> receive(List<Map<String, Object?>> list) =>
      app.catalog.save(archivesFromJson(list));

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    root = Directory.systemTemp.createTempSync('several_reciters');
    Directory(p.join(root.path, 'tmp')).createSync();
    messenger.setMockMethodCallHandler(
      pathProvider,
      (call) async => call.method == 'getTemporaryDirectory'
          ? p.join(root.path, 'tmp')
          : root.path,
    );
    databaseFactory = databaseFactoryFfiNoIsolate;
    await databaseFactory.setDatabasesPath(
      p.join(Directory.systemTemp.path, 'several_reciters_db_$pid'),
    );
    final db = await DatabaseHelper().database;
    await db.delete(DatabaseHelper.downloadQueueTable);
    await db.delete(DatabaseHelper.downloadedSurahsTable);

    host = _Host();
    for (final surah in const [1, 67, 108, 112, 113, 114]) {
      final name = '$surah'.padLeft(3, '0');
      for (final id in const ['basfar', 'ayyub']) {
        // An introduction, except where the basmala is the first verse.
        host.online['$id/$name.zip'] = _zip(
          surah,
          frames: 100,
          first: surah == 1 ? 1 : 0,
        );
      }
      host.online['$wolofArchiveId/$name.zip'] = _zip(
        surah,
        frames: 50,
        seed: 900,
      );
    }
    app = _App(root, host);
    await receive([_voice('basfar'), _voice('ayyub'), _wolof]);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(pathProvider, null);
    root.deleteSync(recursive: true);
  });

  group('a verse heard with its Wolof', () {
    test('is one file, whose length covers both voices', () async {
      await app.download('basfar', 112);
      final verses = await app.audio.getAyahAudios('basfar', 112);
      expect([for (final verse in verses) verse.ayahNumber], [0, 1, 2, 3, 4]);

      final alone = await app.audio.getAyahAudios(
        'basfar',
        112,
        mode: AudioMode.arabicOnly,
      );
      expect(File(verses.first.localPath).lengthSync(), 100 * 208);
      expect(verses.first.duration, alone.first.duration);
      for (final (index, verse) in verses.indexed.skip(1)) {
        expect(
          File(verse.localPath).readAsBytesSync(),
          _verse(100, seed: 1 + index) + _verse(50, seed: 900 + index),
        );
        expect(
          verse.duration!.inMilliseconds,
          closeTo(alone[index].duration!.inMilliseconds * 1.5, 30),
        );
      }
      expect(
        audioModeOfSurah([
          for (final verse in verses) verse.localPath,
        ], 'basfar'),
        AudioMode.arabicAndWolof,
      );
      expect(
        audioModeOf(alone.first.localPath, 'basfar'),
        AudioMode.arabicOnly,
      );
    });

    test('only the last surahs heard take room, and those playing', () async {
      final folder = Directory(p.join(root.path, 'tmp', joinedFolder));
      Set<String> kept() => {
        for (final surah in Directory(p.join(folder.path, 'basfar')).listSync())
          p.basename(surah.path),
      };
      for (final (index, surah) in const [1, 108, 112, 113].indexed) {
        await app.download('basfar', surah);
        await app.audio.getAyahAudios('basfar', surah);
        if (index == 0) app.inPlayer.add(('basfar', 1));
        // The dates of files have a second at best.
        final status = File(
          p.join(
            folder.path,
            'basfar',
            '$surah'.padLeft(3, '0'),
            'files_v1.json',
          ),
        );
        status.setLastModifiedSync(DateTime(2027, 1, 1, 0, index));
      }
      expect(kept(), {'001', '108', '112', '113'});

      app.inPlayer.clear();
      await app.download('basfar', 114);
      await app.audio.getAyahAudios('basfar', 114);
      expect(kept(), {'112', '113', '114'});
    });
  });

  group('the two archives of a surah', () {
    test('are both asked for before anything is downloaded', () async {
      host.held['basfar'] = Completer();
      await app.queue.enqueue('basfar', 112);
      // The app is closed right now.
      final tasks = await app.waiting();
      expect(
        [for (final task in tasks) task.split(' ').first],
        ['basfar/112', '$wolofArchiveId/112'],
      );
      host.held.remove('basfar')!.complete();
      await app.settled();
    });

    test('still come both when the mode changes meanwhile', () async {
      host.held['basfar'] = Completer();
      await app.queue.enqueue('basfar', 112);
      await app.reciters.setMode('basfar', AudioMode.arabicOnly);
      host.held.remove('basfar')!.complete();
      await app.settled();
      expect(await app.archives.isSurahDownloaded(wolofArchiveId, 112), isTrue);
    });

    test('an app closed between them asks only for the second one', () async {
      host.held[wolofArchiveId] = Completer();
      await app.queue.enqueue('basfar', 112);
      await app.until(() => host.requests.contains('$wolofArchiveId/112.zip'));

      host.requests.clear();
      host.held.clear();
      app = _App(root, host);
      await app.queue.initialize();
      await app.settled();
      expect(host.requests, ['$wolofArchiveId/112.zip']);
      expect(await app.downloads.isSurahDownloaded('basfar', 112), isTrue);
    });

    test('have one progress, and end together', () async {
      final seen = <double>[];
      final done = <bool>[];
      final following = app.queue.tasks.listen((tasks) {
        final task = surahDownload(tasks, 'basfar', 112, withWolof: true);
        if (task != null) seen.add(task.progress);
      });
      final completions = app.queue.completedTasks.listen(
        (task) => done.add(task.reciterId == wolofArchiveId),
      );
      await app.download('basfar', 112);
      await pumpEventQueue();
      expect(seen.first, 0);
      expect(seen, orderedEquals([...seen]..sort()));
      expect(seen.last, greaterThanOrEqualTo(0.5));
      expect(done, [false, true]);
      await following.cancel();
      await completions.cancel();
    });
  });

  group('without the Wolof', () {
    setUp(() async {
      host.broken.add(wolofArchiveId);
      await app.download('basfar', 112);
    });

    test('the recitation stays, and is never played instead', () async {
      final surah = await app.downloads.getDownloadedSurah('basfar', 112);
      expect(surah!.isComplete, isFalse);
      expect(surah.isWolofMissing, isTrue);
      expect(await app.audio.getAyahAudios('basfar', 112), isEmpty);
      expect(
        (await app.audio.getSurahAudioStatus('basfar', 112)).isDownloaded,
        isFalse,
      );
    });

    test('Arabic this time does not change the setting', () async {
      final verses = await app.audio.getAyahAudios(
        'basfar',
        112,
        mode: AudioMode.arabicOnly,
      );
      expect(verses, hasLength(5));
      expect(await app.reciters.modeOf('basfar'), AudioMode.arabicAndWolof);
    });

    test('the Quran alone needs nothing more', () async {
      await app.reciters.setMode('basfar', AudioMode.arabicOnly);
      expect(await app.downloads.isSurahDownloaded('basfar', 112), isTrue);
      expect(await app.audio.getAyahAudios('basfar', 112), hasLength(5));
    });

    test('trying again downloads the Wolof only', () async {
      host.broken.clear();
      host.requests.clear();
      expect(await app.queue.retryFailed('basfar', 112), isTrue);
      await app.settled();
      expect(host.requests, ['$wolofArchiveId/112.zip']);
      expect(await app.downloads.isSurahDownloaded('basfar', 112), isTrue);
    });
  });

  group('two reciters', () {
    late AudioManagementCubit cubit;

    setUp(() async {
      if (locator.isRegistered<AudioRepository>()) {
        await locator.unregister<AudioRepository>();
      }
      locator.registerSingleton<AudioRepository>(app.audio);
      cubit = AudioManagementCubit(
        downloadSurahAudioUseCase: DownloadSurahAudioUseCase(app.audio),
        getSurahAudioStatusUseCase: GetSurahAudioStatusUseCase(app.audio),
        getAyahAudiosUseCase: GetAyahAudiosUseCase(app.audio),
        audioPlayerService: AudioPlayerService(),
        downloadRepository: app.downloads,
        downloadQueue: app.queue,
        wolofBytes: (_, _) async => 7000000,
      )..initialize();
    });

    tearDown(() async {
      await cubit.close();
      await locator.unregister<AudioRepository>();
    });

    test('share one Wolof, which goes with the last of them', () async {
      await cubit.downloadSurahAudio('basfar', 112);
      expect(cubit.isSurahDownloaded('basfar', 112), isTrue);
      await cubit.downloadSurahAudio('ayyub', 112);
      expect(host.requests, [
        'basfar/112.zip',
        '$wolofArchiveId/112.zip',
        'ayyub/112.zip',
      ]);

      await cubit.deleteSurahAudio('basfar', 112);
      expect(await app.downloads.isSurahDownloaded('basfar', 112), isFalse);
      expect(await app.audio.getAyahAudios('ayyub', 112), hasLength(5));

      await cubit.deleteSurahAudio('ayyub', 112);
      expect(
        await app.files.isSurahAudioDownloaded(wolofArchiveId, 112),
        isFalse,
      );
    });

    test('take it along even when only the Quran is heard', () async {
      await app.reciters.setMode('basfar', AudioMode.arabicOnly);
      await app.reciters.setMode('ayyub', AudioMode.arabicOnly);
      await cubit.downloadSurahAudio('basfar', 112);
      await cubit.downloadSurahAudio('ayyub', 112);
      expect(host.requests, [
        'basfar/112.zip',
        '$wolofArchiveId/112.zip',
        'ayyub/112.zip',
      ], reason: 'the Wolof already there is not downloaded again');
      expect(cubit.isSurahDownloaded('ayyub', 112), isTrue);
      expect(await app.audio.getAyahAudios('basfar', 112), hasLength(5));

      // Without a connection, the other way to hear him is there at once.
      host.broken.addAll({'basfar', wolofArchiveId});
      await app.reciters.setMode('basfar', AudioMode.arabicAndWolof);
      expect(await app.downloads.isSurahDownloaded('basfar', 112), isTrue);
      final verses = await app.audio.getAyahAudios('basfar', 112);
      expect(
        File(verses[3].localPath).readAsBytesSync(),
        _verse(100, seed: 4) + _verse(50, seed: 903),
      );

      await cubit.deleteSurahAudio('basfar', 112);
      expect(await app.archives.isSurahDownloaded(wolofArchiveId, 112), isTrue);
      await cubit.deleteSurahAudio('ayyub', 112);
      expect(await app.files.versesThere(wolofArchiveId, 112), isEmpty);
    });

    test('many surahs asked for together take it along too', () async {
      await app.reciters.setMode('basfar', AudioMode.arabicOnly);
      await app.queue.enqueueMany('basfar', [112, 113]);
      await app.settled();
      for (final surah in const [112, 113]) {
        expect(
          await app.archives.isSurahDownloaded(wolofArchiveId, surah),
          isTrue,
        );
      }
    });

    test('without it, the Quran alone is downloaded all the same', () async {
      await app.reciters.setMode('basfar', AudioMode.arabicOnly);
      host.broken.add(wolofArchiveId);
      await cubit.downloadSurahAudio('basfar', 112);
      expect(cubit.state, isA<AudioManagementLoaded>());
      expect(cubit.isSurahDownloaded('basfar', 112), isTrue);

      // Asked for with the Wolof, it is said and can be tried again.
      await app.reciters.setMode('basfar', AudioMode.arabicAndWolof);
      expect((await cubit.missingWolof('basfar', 112)).isMissing, isTrue);
      host.broken.clear();
      await cubit.downloadSurahAudio('basfar', 112);
      expect(await app.downloads.isSurahDownloaded('basfar', 112), isTrue);
    });

    test('a recitation that fails is said, even without its Wolof', () async {
      await app.reciters.setMode('basfar', AudioMode.arabicOnly);
      host.broken.add('basfar');
      await cubit.downloadSurahAudio('basfar', 112);
      expect(cubit.state, isA<AudioManagementError>());
      expect(cubit.isSurahDownloaded('basfar', 112), isFalse);
    });

    test('a Wolof that is not online is not asked for', () async {
      await receive([_voice('basfar')]);
      await app.reciters.setMode('basfar', AudioMode.arabicOnly);
      await cubit.downloadSurahAudio('basfar', 112);
      expect(host.requests, ['basfar/112.zip']);
      expect(cubit.state, isA<AudioManagementLoaded>());
    });

    test('the size of the missing Wolof is told', () async {
      host.broken.add(wolofArchiveId);
      await cubit.downloadSurahAudio('basfar', 112);
      expect(cubit.state, isA<AudioManagementError>());
      final missing = await cubit.missingWolof('basfar', 112);
      expect(missing, (isMissing: true, bytes: 7000000));
      expect(
        (await cubit.missingWolof('ayyub', 112)).isMissing,
        isFalse,
        reason: 'the recitation itself is missing',
      );

      // Chosen from the player, while the setting is the Quran alone.
      await app.reciters.setMode('basfar', AudioMode.arabicOnly);
      expect((await cubit.missingWolof('basfar', 112)).isMissing, isFalse);
      expect(
        (await cubit.missingWolof(
          'basfar',
          112,
          mode: AudioMode.arabicAndWolof,
        )).isMissing,
        isTrue,
      );
    });

    test('a corrected Wolof is offered, then heard with both', () async {
      for (final id in const ['basfar', 'ayyub']) {
        await app.download(id, 67);
        await app.audio.getAyahAudios(id, 67);
      }
      expect(await app.corrections.outdatedSurahs('basfar'), isEmpty);

      host.requests.clear();
      host.online['$wolofArchiveId/067.zip'] = _zip(67, frames: 50, seed: 500);
      await receive([
        _voice('basfar'),
        _voice('ayyub'),
        _voice(wolofArchiveId, content: 'wolof', versions: {67: 2}),
      ]);
      final [correction] = await app.corrections.outdatedSurahs('basfar');
      expect(correction.versions, {wolofArchiveId: 2});
      expect(correction.megabytes, 7);
      expect(host.requests, isEmpty, reason: 'nothing without an agreement');

      await app.corrections.dismiss('basfar', [correction]);
      expect(await app.corrections.dismissedSurahs('basfar', [correction]), {
        67,
      });

      await app.queue.enqueueUpdates(wolofArchiveId, [
        67,
      ], mobileDataAllowed: true);
      await app.settled();
      expect(host.requests, ['$wolofArchiveId/067.zip']);
      expect(await app.corrections.outdatedSurahs('ayyub'), isEmpty);
      for (final id in const ['basfar', 'ayyub']) {
        final verses = await app.audio.getAyahAudios(id, 67);
        expect(
          File(verses[3].localPath).readAsBytesSync(),
          _verse(100, seed: 4) + _verse(50, seed: 503),
          reason: id,
        );
      }
    });
  });

  group('the catalogue', () {
    test('a video needs a clear yes', () {
      bool allowed(Object? value) => archivesFromJson([
        _voice('basfar', allowVideoExport: value),
      ]).single.allowVideoExport;
      expect(allowed(null), isFalse);
      expect(allowed(false), isFalse);
      expect(allowed('true'), isFalse);
      expect(allowed(true), isTrue);
    });

    test('is not trusted with any address, nor any folder', () {
      List<Object?> ids(Map<String, Object?> voice) => [
        for (final archive in archivesFromJson([voice, _wolof])) archive.id,
      ];
      expect(ids(_voice('a', baseUrl: 'https://example.com/a')), [
        wolofArchiveId,
      ]);
      expect(
        ids(
          _voice('a', baseUrl: 'https://github.com/saliouseck2009/../other/a'),
        ),
        [wolofArchiveId],
      );
      expect(ids(_voice('../a')), [wolofArchiveId]);
      expect(ids({'id': 'imamsarr', 'availableSurahs': []}), [wolofArchiveId]);
    });

    test('is kept for a launch without network', () async {
      app = _App(root, host);
      expect(
        [for (final reciter in await app.reciters.getReciters()) reciter.id],
        [wolofArchiveId, 'basfar', 'ayyub'],
      );
    });

    test('says how a voice is kept', () {
      const url = '$_releases/files/{surah}{ayah}.mp3';
      AudioArchive? read(Map<String, Object?> more) => archivesFromJson([
        {..._voice('a'), ...more},
      ]).firstOrNull;

      expect(read({})!.urlOf(2), endsWith('/a/002.zip'));
      expect(read({'layout': 'zip'})!.verseUrl, isNull);
      final apart = read({'layout': 'files', 'verseUrl': url})!;
      expect(apart.urlOf(2), endsWith('/a/002.json'));
      expect(
        verseAddress(apart.verseUrl!, 2, 7),
        endsWith('/files/002007.mp3'),
      );
      expect(archivesFromJson(archivesToJson([apart])), [apart]);

      for (final wrong in [
        {'layout': 'files'},
        {'layout': 'files', 'verseUrl': '$_releases/files/{surah}.mp3'},
        {'layout': 'files', 'verseUrl': 'https://a.com/{surah}{ayah}.mp3'},
        {
          'layout': 'files',
          'verseUrl':
              'https://github.com/saliouseck2009/../a/{surah}{ayah}.mp3',
        },
        {'layout': 'later'},
      ]) {
        expect(read(wrong), isNull, reason: '$wrong');
      }
    });

    test(
      'a voice with one file per verse, downloaded then corrected',
      () async {
        void publish(int seed) {
          final list = <String, Object>{};
          for (var ayah = 0; ayah <= 4; ayah++) {
            final bytes = _verse(100, seed: seed + ayah);
            host.online['files/112-00$ayah.mp3'] = bytes;
            list['$ayah'] = {
              'bytes': bytes.length,
              'crc': getCrc32(bytes),
              'ms': 2600,
            };
          }
          host.online['apart/112.json'] = utf8.encode(
            jsonEncode({'verses': list}),
          );
        }

        Future<void> offer(int version) => receive([
          {
            ..._voice('apart', version: version),
            'layout': 'files',
            'verseUrl': '$_releases/files/{surah}-{ayah}.mp3',
          },
          _wolof,
        ]);
        Future<List<int>> second() => File(
          p.join(root.path, 'quran_audio', 'apart', '112', '112-002.mp3'),
        ).readAsBytes();

        publish(1);
        await offer(1);
        await app.download('apart', 112);
        expect(await app.audio.getAyahAudios('apart', 112), hasLength(5));
        expect(await second(), _verse(100, seed: 3));

        publish(300);
        await offer(2);
        final corrections = await app.corrections.outdatedSurahs('apart');
        expect(corrections, hasLength(1));
        await app.files.downloadSurahAudio('apart', 112);
        expect(await second(), _verse(100, seed: 302));
        expect(await app.corrections.outdatedSurahs('apart'), isEmpty);
      },
    );

    test('a voice taken out is left, and its files can be deleted', () async {
      await app.reciters.setSelectedReciterId('basfar');
      final withFiles = ReciterLocalDataSource(
        catalog: app.catalog,
        hasFiles: (id) async => id == 'basfar',
        isOpen: () => true,
      );
      expect(await withFiles.takeWithdrawnSelection(), isNull);

      await receive([_voice('ayyub'), _wolof]);
      expect(await withFiles.getSelectedReciterId(), 'imamsarr');
      expect(await withFiles.takeWithdrawnSelection(), 'Voice basfar');
      expect(await withFiles.takeWithdrawnSelection(), isNull);

      final reciters = await withFiles.getReciters();
      expect(
        [for (final reciter in reciters) (reciter.id, reciter.isAvailable)],
        [('imamsarr', true), ('ayyub', true), ('basfar', false)],
      );
      expect(reciters.last.modes, [AudioMode.arabicOnly]);
      expect(await app.reciters.getReciters(), hasLength(2));
    });

    test('before the first list, a restored choice waits', () async {
      SharedPreferences.setMockInitialValues({'selected_reciter_id': 'basfar'});
      app = _App(root, host);
      expect(await app.reciters.getSelectedReciterId(), 'imamsarr');
      expect(await app.reciters.takeWithdrawnSelection(), isNull);
      await receive([_voice('basfar'), _wolof]);
      expect(await app.reciters.getSelectedReciterId(), 'basfar');
    });
  });

  group('the reciter offered at first', () {
    ({String id, AudioMode? mode})? offered;
    var isOpen = true;
    late ReciterLocalDataSource reciters;

    Future<Set<String>> written() async =>
        {...(await SharedPreferences.getInstance()).getKeys()}
          ..remove('audio_catalog_v1');

    setUp(() {
      offered = null;
      reciters = ReciterLocalDataSource(
        catalog: app.catalog,
        defaultReciter: () => offered,
        isOpen: () => isOpen,
      );
      isOpen = true;
    });

    test('is Imam Sarr, then the one of the config once it comes', () async {
      isOpen = false;
      expect(await reciters.getSelectedReciterId(), 'imamsarr');
      expect(await written(), isEmpty, reason: 'reading writes nothing');
      isOpen = true;

      offered = (id: 'basfar', mode: AudioMode.arabicOnly);
      expect(await reciters.getSelectedReciterId(), 'basfar');
      expect(await reciters.modeOf('basfar'), AudioMode.arabicOnly);

      // The first download keeps him, and the way he is heard.
      await reciters.keepSelection();
      offered = null;
      expect(await reciters.getSelectedReciterId(), 'basfar');
      expect(await reciters.modeOf('basfar'), AudioMode.arabicOnly);
    });

    test('never replaces a choice already made', () async {
      await reciters.setSelectedReciterId('imamsarr');
      offered = (id: 'basfar', mode: null);
      expect(await reciters.getSelectedReciterId(), 'imamsarr');
      await reciters.keepSelection();
      expect(await reciters.getSelectedReciterId(), 'imamsarr');
    });

    test('is the first voice when the config names nobody known', () async {
      offered = (id: 'nobody', mode: null);
      expect(await reciters.getSelectedReciterId(), 'basfar');
      // Imam Sarr is then his Wolof alone.
      offered = (id: 'imamsarr', mode: null);
      expect(await reciters.getSelectedReciterId(), wolofArchiveId);
      expect(await reciters.modeOf(wolofArchiveId), AudioMode.wolofOnly);
      // Nobody to offer: as before.
      await receive([_wolof]);
      expect(await reciters.getSelectedReciterId(), 'imamsarr');
    });
  });

  group('the switch of the separate recordings', () {
    Future<List<String>> listed() async => [
      for (final reciter in await app.reciters.getReciters())
        reciter.isClosed ? '${reciter.id} (closed)' : reciter.id,
    ];
    Future<String> selected() => app.reciters.getSelectedReciterId();

    /// Listening or downloading: a choice.
    Future<void> hear() => app.audio.keepSelection();

    setUp(() => app.offered = (id: 'ayyub', mode: null));

    test('a new user, nothing heard yet', () async {
      app.isOpen = false;
      expect(await listed(), ['imamsarr']);
      expect(await selected(), 'imamsarr');
      expect(await app.reciters.imamId(), 'imamsarr');

      app.isOpen = true;
      expect(await selected(), 'ayyub');
      expect(await app.reciters.modeOf('ayyub'), AudioMode.arabicAndWolof);
      expect(await listed(), [wolofArchiveId, 'basfar', 'ayyub']);
      expect(await app.reciters.imamId(), wolofArchiveId);

      await hear();
      app.offered = null;
      expect(await selected(), 'ayyub');
    });

    test(
      'offline, or before the list of voices: Imam Sarr as before',
      () async {
        SharedPreferences.setMockInitialValues({});
        app = _App(root, host);
        expect(await selected(), 'imamsarr');
        expect(await listed(), ['imamsarr']);
      },
    );

    test('someone who has version 1.4.1 changes nothing', () async {
      // It writes this at its first launch.
      SharedPreferences.setMockInitialValues({
        'selected_reciter_id': 'imamsarr',
      });
      app = _App(root, host)..offered = (id: 'ayyub', mode: null);
      await receive([_voice('basfar'), _voice('ayyub'), _wolof]);
      for (final isOpen in [false, true]) {
        app.isOpen = isOpen;
        expect(await selected(), 'imamsarr');
        expect(await app.reciters.modeOf('imamsarr'), AudioMode.arabicAndWolof);
        expect(await app.reciters.imamId(), 'imamsarr');
      }
      expect(await listed(), ['imamsarr', 'basfar', 'ayyub']);

      // Trying another voice does not take his recordings away.
      await app.reciters.setSelectedReciterId('basfar');
      expect(await listed(), ['imamsarr', 'basfar', 'ayyub']);
      expect(await app.reciters.imamId(), 'imamsarr');
      await app.reciters.setSelectedReciterId('imamsarr');
      expect(await selected(), 'imamsarr');
    });

    test('someone who heard something before the switch opens', () async {
      app.isOpen = false;
      await hear();
      app.isOpen = true;
      expect(await selected(), 'imamsarr');
      expect(await listed(), ['imamsarr', 'basfar', 'ayyub']);
    });

    test('a download that failed is not a choice', () async {
      app.isOpen = false;
      await app.download('imamsarr', 112);
      expect(await app.waiting(), ['imamsarr/112 failed']);
      app.isOpen = true;
      expect(await selected(), 'ayyub');
    });

    test('so does someone who only chose the way to hear him', () async {
      app.isOpen = false;
      await app.reciters.setMode('imamsarr', AudioMode.wolofOnly);
      app.isOpen = true;
      expect(await selected(), 'imamsarr');
      expect(await app.reciters.modeOf('imamsarr'), AudioMode.wolofOnly);
    });

    test('closed again, a reciter stays with what is on the phone', () async {
      await app.download('ayyub', 112);
      await app.download('basfar', 113);
      app.isOpen = false;
      expect(await selected(), 'ayyub');
      expect(await listed(), ['imamsarr', 'basfar (closed)', 'ayyub (closed)']);
      expect(await app.reciters.takeWithdrawnSelection(), isNull);
      host.requests.clear();
      expect(await app.audio.getAyahAudios('ayyub', 112), hasLength(5));

      // Nothing more of him comes, but the Wolof still does.
      await app.download('ayyub', 114);
      expect(host.requests, ['$wolofArchiveId/114.zip']);
      expect(await app.downloads.isSurahDownloaded('ayyub', 114), isFalse);

      // Opened again: nothing to do again.
      app.isOpen = true;
      expect(await selected(), 'ayyub');
      expect(await listed(), [wolofArchiveId, 'basfar', 'ayyub']);
      expect(await app.audio.getAyahAudios('ayyub', 112), hasLength(5));
    });

    test('Imam Sarr heard once meanwhile changes no setting', () async {
      await app.download('ayyub', 112);
      app.isOpen = false;
      await hear();
      expect(await selected(), 'ayyub');
      expect(await app.reciters.imamId(), wolofArchiveId);
    });

    test('a corrected surah of a closed voice is not offered', () async {
      await app.download('ayyub', 112);
      await receive([_voice('ayyub', version: 2), _wolof]);
      expect(await app.corrections.outdatedSurahs('ayyub'), hasLength(1));
      app.isOpen = false;
      expect(await app.corrections.outdatedSurahs('ayyub'), isEmpty);
    });

    test('a voice taken out goes back to Imam Sarr, switch or not', () async {
      await app.download('ayyub', 112);
      await receive([_voice('basfar'), _wolof]);
      for (final isOpen in [false, true]) {
        app.isOpen = isOpen;
        await app.reciters.setSelectedReciterId('ayyub');
        expect(await app.reciters.takeWithdrawnSelection(), 'Voice ayyub');
        expect(await selected(), 'imamsarr');
        expect((await listed()).first, 'imamsarr');
      }
    });
  });

  group('the Wolof of Imam Sarr, listened to by itself', () {
    late AudioManagementCubit cubit;

    setUp(() async {
      locator.registerSingleton<AudioRepository>(app.audio);
      cubit = AudioManagementCubit(
        downloadSurahAudioUseCase: DownloadSurahAudioUseCase(app.audio),
        getSurahAudioStatusUseCase: GetSurahAudioStatusUseCase(app.audio),
        getAyahAudiosUseCase: GetAyahAudiosUseCase(app.audio),
        audioPlayerService: AudioPlayerService(),
        downloadRepository: app.downloads,
        downloadQueue: app.queue,
      );
      await app.reciters.setSelectedReciterId('basfar');
    });
    tearDown(() async {
      await cubit.close();
      await locator.unregister<AudioRepository>();
    });
    Future<bool> isOwn() =>
        app.downloads.isSurahDownloaded(wolofArchiveId, 112);

    test('is heard as it is, and never from the older recordings', () async {
      await cubit.downloadSurahAudio(wolofArchiveId, 112);
      expect(host.requests, ['$wolofArchiveId/112.zip']);
      final verses = await app.audio.getAyahAudios(wolofArchiveId, 112);
      expect(verses.last.localPath, contains('/$wolofArchiveId/112/'));
      expect(
        audioModeOf(verses.last.localPath, wolofArchiveId),
        AudioMode.wolofOnly,
      );
    });

    test('stays when the reciter who shares it is deleted', () async {
      await cubit.downloadSurahAudio(wolofArchiveId, 112);
      await cubit.downloadSurahAudio('basfar', 112);
      await cubit.deleteSurahAudio('basfar', 112);
      expect(await isOwn(), isTrue);
      expect(await app.audio.getAyahAudios(wolofArchiveId, 112), isNotEmpty);

      await cubit.deleteSurahAudio(wolofArchiveId, 112);
      expect(await isOwn(), isFalse);
      expect(await app.files.versesThere(wolofArchiveId, 112), isEmpty);
    });

    test('downloaded for a reciter only, it goes with him', () async {
      await cubit.downloadSurahAudio('basfar', 112);
      expect(await isOwn(), isFalse);
      // Kept without downloading it again.
      host.requests.clear();
      await cubit.downloadSurahAudio(wolofArchiveId, 112);
      expect(host.requests, isEmpty);
      expect(await isOwn(), isTrue);

      // Deleted here, it stays for the reciter.
      await cubit.deleteSurahAudio(wolofArchiveId, 112);
      expect(await isOwn(), isFalse);
      expect(await app.downloads.isSurahDownloaded('basfar', 112), isTrue);
      await cubit.deleteSurahAudio('basfar', 112);
      expect(await app.files.versesThere(wolofArchiveId, 112), isEmpty);
    });

    test('is kept when it is asked for before it is there', () async {
      await app.reciters.setMode('basfar', AudioMode.arabicOnly);
      host.broken.add(wolofArchiveId);
      await cubit.downloadSurahAudio('basfar', 112);
      expect(await app.archives.isSurahDownloaded(wolofArchiveId, 112), false);
      host.broken.clear();
      await cubit.downloadSurahAudio(wolofArchiveId, 112);
      expect(await isOwn(), isTrue);
      await cubit.deleteSurahAudio('basfar', 112);
      expect(await isOwn(), isTrue);
    });
  });

  test('the names of the modes in the settings never change', () {
    expect(
      jsonEncode([for (final mode in AudioMode.values) mode.key]),
      '['
      '"arabic_wolof","wolof","arabic"]',
    );
  });
}
