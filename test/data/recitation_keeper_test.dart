import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/services/audio_network.dart';
import 'package:wolof_quran/core/services/verse_completion.dart';
import 'package:wolof_quran/data/datasources/audio_catalog_data_source.dart';
import 'package:wolof_quran/data/datasources/audio_local_data_source.dart';
import 'package:wolof_quran/data/datasources/joined_audio_data_source.dart';
import 'package:wolof_quran/data/datasources/recitation_keeper.dart';
import 'package:wolof_quran/data/datasources/recitation_service_data_source.dart';
import 'package:wolof_quran/data/datasources/surah_files_store.dart';
import 'package:wolof_quran/data/datasources/verse_archive_data_source.dart';
import 'package:wolof_quran/data/datasources/verse_fetcher.dart';
import 'package:wolof_quran/data/models/audio_catalog_json.dart';
import 'package:wolof_quran/data/repositories/audio_repository_impl.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';

import '../support/fake_mp3.dart';

const _site = 'https://mirrors.quranicaudio.com/everyayah/Husary_64kbps';

Uint8List _file(String name, [int seed = 0]) =>
    fakeFoundationMp3(frames: 20, seed: name.hashCode + seed);

/// Our server, and the site of the recitations.
class _Internet implements HttpClientAdapter {
  bool isUp = true;
  bool isServerUp = true;

  /// Null: the voice is not in the answer.
  Map<String, Object?>? husary = {'state': 'ok', 'keep_for_s': 604800};
  String? wrongAnswer;
  String folder = _site;
  Set<String> missing = {};
  Map<String, String> others = {};
  int asked = 0;
  final List<String> heads = [];
  final List<String> verses = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final isServer = options.uri.host.endsWith('workers.dev');
    if (isServer) asked++;
    if (!isUp) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    if (isServer) {
      if (!isServerUp) return ResponseBody.fromString('oops', 500);
      return ResponseBody.fromString(
        wrongAnswer ??
            jsonEncode({
              'version': 1,
              'voices': [
                if (husary case final voice?)
                  {
                    'id': 'husary',
                    'url': '$folder/{sss}{aaa}.mp3',
                    'missing': [...missing],
                    'other_urls': others,
                    ...voice,
                  },
              ],
            }),
        200,
      );
    }
    final url = '${options.uri}';
    if (options.method == 'HEAD') {
      heads.add(url);
      return ResponseBody.fromBytes(const [], 200);
    }
    verses.add(url);
    final bytes = _file(url);
    return ResponseBody.fromBytes(
      bytes,
      200,
      headers: {
        'content-length': ['${bytes.length}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Wifi implements AudioNetwork {
  NetworkKind kind = NetworkKind.wifi;

  @override
  Future<NetworkKind> current() async => kind;

  @override
  Stream<NetworkKind> get changes => const Stream.empty();
}

/// The rules of `docs/quiz/PROPOSITION-QURAN-FOUNDATION.md`, one after the
/// other, on real files.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory root;
  late _Internet internet;
  late _Wifi network;
  late SharedPreferences prefs;
  late AudioCatalogDataSource catalog;
  late RecitationServiceDataSource service;
  late AudioLocalDataSource files;
  late JoinedAudioDataSource joined;
  late VerseFetcher fetcher;
  late AudioRepositoryImpl audio;
  late RecitationKeeper keeper;
  late DateTime now;
  final inUse = <(String, int)>{};
  final undone = <String>[];

  void later(Duration time) => now = now.add(time);

  /// The app opened again over the same files.
  void launch() {
    final dio = Dio()..httpClientAdapter = internet;
    service = RecitationServiceDataSource(
      dio: dio,
      prefs: prefs,
      now: () => now,
      patience: const Duration(seconds: 2),
    );
    catalog = AudioCatalogDataSource(
      isRemoved: (id) => service.isRemoved(id),
      removals: service.removals,
    );
    files = AudioLocalDataSource(
      dio,
      catalog: catalog,
      recitationState: (id) => service.stateOf(id),
      now: () => now,
      fetchMissing: (id, surah, {onProgress}) async {
        await fetcher.fetchAll(id, surah, onProgress: onProgress);
        return true;
      },
    );
    fetcher = VerseFetcher(
      archives: VerseArchiveDataSource(dio),
      store: files.files,
      network: network,
      temporary: () async => root,
      isMobileDataAllowed: () => false,
      keepersOf: (id, surah) async =>
          await files.isSurahAudioDownloaded(id, surah)
          ? files.keepersOf(id, surah)
          : const {},
      addressOf: files.addressOf,
      retryDelays: const [Duration(milliseconds: 10)],
    );
    joined = JoinedAudioDataSource();
    audio = AudioRepositoryImpl(
      files,
      joinedDataSource: joined,
      receivedVersion: files.receivedVersion,
      wolofReleaser: files.releaseWolof,
      beforePlaying: (id, surah) => keeper.beforePlaying(id, surah),
    );
    keeper = RecitationKeeper(
      audio: files,
      joined: joined,
      catalog: catalog,
      service: service,
      prefs: prefs,
      isInUse: (id, surah) => inUse.contains((id, surah)),
      removeDownload: (id, surah) async => undone.add('$id/$surah'),
      fetchAgain: (id, surah) async {
        fetcher.start(await fetcher.open(surah: surah, archives: [id]));
      },
      selectedReciter: () async => imamSarrId,
      now: () => now,
    );
  }

  Future<void> receive({bool isWithdrawn = false}) => catalog.save(
    archivesFromJson([
      {
        'id': 'husary',
        'name': 'Al-Husary',
        'arabicName': 'x',
        'content': 'arabic',
        'layout': 'foundation',
        'verseUrl': '$_site/{surah}{ayah}.mp3',
        if (isWithdrawn) 'withdrawn': true,
        'surahs': {
          for (final surah in const [1, 108, 112])
            '$surah': {'bytes': 90000, 'version': 1},
        },
      },
    ]),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    root = Directory.systemTemp.createTempSync('recitation_keeper');
    Directory(p.join(root.path, 'tmp')).createSync();
    messenger.setMockMethodCallHandler(
      pathProvider,
      (call) async => call.method == 'getTemporaryDirectory'
          ? p.join(root.path, 'tmp')
          : root.path,
    );
    now = DateTime(2026, 12, 28, 12);
    internet = _Internet();
    network = _Wifi();
    inUse.clear();
    undone.clear();
    launch();
    await receive();
    await service.ask();
    internet.asked = 0;
  });

  tearDown(() async {
    await fetcher.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    messenger.setMockMethodCallHandler(pathProvider, null);
    root.deleteSync(recursive: true);
  });

  String folderOf(String id, int surah) => p.join(
    root.path,
    AudioLocalDataSource.folderName,
    id,
    '$surah'.padLeft(3, '0'),
  );
  Set<int> onPhone(int surah) {
    final folder = Directory(folderOf('husary', surah));
    return {
      if (folder.existsSync())
        for (final file in folder.listSync())
          ?SurahFilesStore.ayahOf(p.basename(file.path)),
    };
  }

  const whole = {0, 1, 2, 3, 4};
  String url(String name) => '$_site/$name.mp3';

  /// The surah is heard: the app fetches it by itself.
  Future<void> hear(int surah) async {
    final request = await fetcher.open(surah: surah, archives: ['husary']);
    fetcher.start(request);
    await request.done;
  }

  /// « Télécharger ».
  Future<void> download(int surah) => files.downloadSurahAudio('husary', surah);

  /// Its Wolof is there too, and both were put together.
  Future<List<AyahAudio>> join(int surah) async {
    final folder = Directory(folderOf(wolofArchiveFor('husary'), surah))
      ..createSync(recursive: true);
    for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) {
      File(
        p.join(folder.path, SurahFilesStore.fileName(surah, ayah)),
      ).writeAsBytesSync(
        Uint8List.sublistView(
          fakeFoundationMp3(frames: 10, seed: 700 + ayah),
          fakeFoundationFrameSize,
        ),
      );
    }
    await SurahFilesStore.describe(
      folder.path,
      surah,
      source: 'x',
      keepFor: const {},
    );
    return joined.joined(
      await files.versesThere('husary', surah),
      await files.versesThere(wolofArchiveFor('husary'), surah),
      version: '1',
    );
  }

  bool isJoined(int surah) => Directory(
    p.join(root.path, 'tmp', joinedFolder, 'husary', '$surah'.padLeft(3, '0')),
  ).existsSync();

  test('a surah comes verse by verse, opened by the basmala', () async {
    await hear(112);
    expect(onPhone(112), whole);
    expect(
      File(p.join(folderOf('husary', 112), '112-000.mp3')).readAsBytesSync(),
      _file(url('001001')),
    );
    expect((await files.files.read('husary', 112))!.keepFor, isEmpty);
  });

  test(
    'a verse and its Wolof are one sound, without the header between',
    () async {
      await hear(112);
      final verses = await join(112);
      expect(File(verses[1].localPath).readAsBytesSync(), [
        ..._file(url('112001')).skip(fakeFoundationFrameSize),
        ...fakeFoundationMp3(
          frames: 10,
          seed: 701,
        ).skip(fakeFoundationFrameSize),
      ]);
    },
  );

  group('what the person did not ask to keep', () {
    test('goes seven days after it came, even without internet', () async {
      await hear(112);
      await join(112);
      later(const Duration(days: 6, hours: 23));
      await keeper.sweep();
      expect(onPhone(112), whole);
      expect(isJoined(112), isTrue);

      internet.isUp = false;
      later(const Duration(hours: 2));
      launch();
      await keeper.check();
      expect(onPhone(112), isEmpty);
      expect(isJoined(112), isFalse);
    });

    test('is not played once late, without the app being opened', () async {
      await hear(112);
      later(const Duration(days: 8));
      expect(
        await audio.getAyahAudios('husary', 112, mode: AudioMode.arabicOnly),
        isEmpty,
      );
      expect(onPhone(112), isEmpty);
    });

    test('counts from the day each verse came', () async {
      final request = await fetcher.open(
        surah: 112,
        archives: ['husary'],
        ayahs: {1, 2},
      );
      fetcher.start(request);
      await request.done;
      final first = onPhone(112);
      later(const Duration(days: 4));
      await hear(112);
      later(const Duration(days: 4));
      await keeper.sweep();
      expect(onPhone(112), whole.difference(first));
    });

    test('goes too when the clock was put back', () async {
      await hear(112);
      now = now.subtract(const Duration(days: 30));
      await keeper.sweep();
      expect(onPhone(112), isEmpty);
    });

    test('waits for the end of its surah', () async {
      await hear(112);
      later(const Duration(days: 8));
      inUse.add(('husary', 112));
      await keeper.sweep();
      expect(onPhone(112), whole);
      inUse.clear();
      await keeper.sweepLeft();
      expect(onPhone(112), isEmpty);
    });
  });

  group('what the person keeps', () {
    test('« Télécharger » stays while our server answers', () async {
      await download(112);
      for (var day = 0; day < 30; day += 5) {
        later(const Duration(days: 5));
        await keeper.check();
      }
      expect(onPhone(112), whole);
      expect(await files.isSurahAudioDownloaded('husary', 112), isTrue);
      expect(undone, isEmpty);
    });

    test('so does what was heard, once the question had a yes', () async {
      expect(keeper.keepsListened, isNull);
      await keeper.setKeepsListened(true);
      await hear(112);
      later(const Duration(days: 9));
      await keeper.check();
      expect(onPhone(112), whole);

      // And a no, later, applies at once.
      await keeper.setKeepsListened(false);
      expect(onPhone(112), isEmpty);
    });

    test('is asked about again before it goes for being late', () async {
      await download(112);
      later(const Duration(days: 20));
      // Straight to the player: nothing asked the server before.
      final verses = await audio.getAyahAudios(
        'husary',
        112,
        mode: AudioMode.arabicOnly,
      );
      expect(verses, hasLength(5));
      expect(internet.asked, 1);
    });

    test('stays and plays without internet', () async {
      await download(112);
      later(const Duration(days: 60));
      internet.isUp = false;
      await keeper.check();
      expect(onPhone(112), whole);
      expect(
        await audio.getAyahAudios('husary', 112, mode: AudioMode.arabicOnly),
        hasLength(5),
      );
    });

    test('goes when our server is silent and the internet is there', () async {
      await download(112);
      await join(112);
      internet.isServerUp = false;
      later(const Duration(days: 6));
      await keeper.check();
      expect(onPhone(112), whole);
      expect(internet.heads, isEmpty);

      later(const Duration(days: 2));
      await keeper.check();
      expect(internet.heads, [url('001001')]);
      expect(onPhone(112), isEmpty);
      expect(isJoined(112), isFalse);
      expect(await files.isSurahAudioDownloaded('husary', 112), isFalse);
      expect(undone, contains('husary/112'));
      // The Wolof is ours.
      expect(
        await files.versesThere(wolofArchiveFor('husary'), 112),
        hasLength(4),
      );
      // Listening again still works.
      await hear(112);
      expect(onPhone(112), whole);
    });

    test(
      'a voice our server does not speak of goes when its time is over',
      () async {
        await download(112);
        internet.husary = null;
        later(const Duration(days: 5));
        await keeper.check();
        expect(onPhone(112), whole);
        later(const Duration(days: 3));
        await keeper.check();
        expect(onPhone(112), isEmpty);
      },
    );

    test('five minutes are enough on the trial server', () async {
      internet.husary = {'state': 'ok', 'keep_for_s': 300};
      await service.ask();
      await download(112);
      await hear(108);
      later(const Duration(minutes: 10));
      internet.isUp = false;
      await keeper.sweep();
      expect(onPhone(112), whole);

      later(const Duration(minutes: 10));
      internet.isUp = true;
      await keeper.sweep();
      expect(onPhone(112), whole);

      later(const Duration(minutes: 10));
      internet.isServerUp = false;
      await keeper.sweep();
      expect(onPhone(112), isEmpty);
      // What was only heard has its own week.
      expect(onPhone(108), {0, 1, 2, 3});
    });
  });

  group('what Quran Foundation changes', () {
    test('a verse taken away goes at once, and is not asked again', () async {
      await download(112);
      await join(112);
      internet.missing = {'112:2'};
      later(const Duration(days: 1, hours: 1));
      internet.verses.clear();
      await keeper.check();
      expect(onPhone(112), {0, 1, 3, 4});
      expect(isJoined(112), isFalse);
      await pumpEventQueue();
      expect(internet.verses, isEmpty);
      // The surah is whole without it.
      expect(
        await audio.getAyahAudios('husary', 112, mode: AudioMode.arabicOnly),
        hasLength(4),
      );
    });

    test(
      'a verse at another address is replaced, one downloaded too',
      () async {
        await download(112);
        const other = 'https://verses.quran.com/Husary/mp3/112002.mp3?v=2';
        internet.others = {'112:2': other};
        later(const Duration(days: 1, hours: 1));
        internet.verses.clear();
        await keeper.check();
        for (var i = 0; i < 100 && onPhone(112).length < 5; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(internet.verses, [other]);
        expect(
          File(
            p.join(folderOf('husary', 112), '112-002.mp3'),
          ).readAsBytesSync(),
          _file(other),
        );
      },
    );

    test('… but not with mobile data the person did not allow', () async {
      await download(112);
      internet.others = {'112:2': 'https://verses.quran.com/a.mp3'};
      later(const Duration(days: 1, hours: 1));
      network.kind = NetworkKind.mobile;
      internet.verses.clear();
      await keeper.check();
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(internet.verses, isEmpty);
      expect(onPhone(112), {0, 1, 3, 4});
    });

    test(
      'a voice taken away is erased, with all that was made from it',
      () async {
        await download(112);
        await hear(108);
        await join(112);
        internet.husary = {'state': 'removed'};
        later(const Duration(days: 1, hours: 1));
        await keeper.check();
        expect(onPhone(112), isEmpty);
        expect(onPhone(108), isEmpty);
        expect(isJoined(112), isFalse);
        expect(undone, contains('husary/112'));
        expect((await catalog.load()).byId('husary')!.isWithdrawn, isTrue);
        // Even after a launch without network.
        internet.isUp = false;
        launch();
        expect((await catalog.load()).byId('husary')!.isWithdrawn, isTrue);
      },
    );

    test('our own catalogue can take it away too', () async {
      await download(112);
      await receive(isWithdrawn: true);
      await keeper.sweep();
      expect(onPhone(112), isEmpty);
    });
  });

  group('our server', () {
    test('is asked once a day, and an hour after a failure', () async {
      await hear(112);
      await keeper.check();
      expect(internet.asked, 0);
      later(const Duration(hours: 25));
      await keeper.check();
      expect(internet.asked, 1);

      later(const Duration(hours: 25));
      internet.isServerUp = false;
      await keeper.check();
      await keeper.check();
      expect(internet.asked, 2);
      later(const Duration(minutes: 61));
      await keeper.check();
      expect(internet.asked, 3);
    });

    test('is not asked by who listens to Imam Sarr', () async {
      later(const Duration(days: 3));
      await keeper.check();
      expect(internet.asked, 0);
    });

    test('a wrong answer changes nothing of the last one', () async {
      final former = service.stateOf('husary')!.toJson();
      for (final answer in ['', '<html>', '{"version":2,"voices":[]}']) {
        internet.wrongAnswer = answer;
        expect(await service.ask(), isFalse);
      }
      expect(service.stateOf('husary')!.toJson(), former);
      launch();
      expect(service.stateOf('husary')!.toJson(), former);
    });
  });
}
