import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/services/audio_network.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/core/services/listening_service.dart';
import 'package:wolof_quran/core/services/verse_completion.dart';
import 'package:wolof_quran/data/datasources/audio_cache_keeper.dart';
import 'package:wolof_quran/data/datasources/audio_catalog_data_source.dart';
import 'package:wolof_quran/data/datasources/audio_local_data_source.dart';
import 'package:wolof_quran/data/datasources/joined_audio_data_source.dart';
import 'package:wolof_quran/data/datasources/reciter_local_data_source.dart';
import 'package:wolof_quran/data/datasources/surah_files_store.dart';
import 'package:wolof_quran/data/datasources/verse_archive_data_source.dart';
import 'package:wolof_quran/data/datasources/verse_fetcher.dart';
import 'package:wolof_quran/data/datasources/wolof_only_audio_data_source.dart';
import 'package:wolof_quran/data/models/audio_catalog_json.dart';
import 'package:wolof_quran/data/repositories/audio_repository_impl.dart';
import 'package:wolof_quran/data/repositories/listening_repository_impl.dart';
import 'package:wolof_quran/domain/entities/arriving_audio.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';

import '../../support/fake_audio_platform.dart';
import '../../support/fake_mp3.dart';

const _releases = 'https://github.com/saliouseck2009/quran/releases/download';

Uint8List _verse(int frames, int seed) => Uint8List.sublistView(
  fakeMp3(frames: frames, borrowed: 0, seed: seed),
  fakeMp3FrameSize,
);

Uint8List _zip(int surah, {required int seed, int frames = 40}) {
  final archive = Archive();
  for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) {
    final bytes = _verse(frames, seed + ayah);
    archive.addFile(
      ArchiveFile(SurahFilesStore.fileName(surah, ayah), bytes.length, bytes)
        ..compression = CompressionType.none,
    );
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

/// GitHub: gives parts of its archives, while [isUp].
class _Host implements HttpClientAdapter {
  final Map<String, Uint8List> online = {};
  bool isUp = true;
  int sent = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.pathSegments;
    final file = online['${path[path.length - 2]}/${path.last}'];
    if (!isUp) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    if (file == null) return ResponseBody.fromBytes(const [], 404);
    final range = options.headers.entries
        .firstWhere((header) => header.key.toLowerCase() == 'range')
        .value
        .toString();
    final [start, end] = range
        .split('=')
        .last
        .split('-')
        .map(int.parse)
        .toList();
    final last = min(end, file.length - 1);
    final bytes = file.sublist(start, last + 1);
    sent += bytes.length;
    return ResponseBody(
      Stream.value(bytes),
      206,
      headers: {
        'content-range': ['bytes $start-$last/${file.length}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Network implements AudioNetwork {
  NetworkKind kind = NetworkKind.wifi;
  final _changes = StreamController<NetworkKind>.broadcast(sync: true);

  @override
  Future<NetworkKind> current() async => kind;

  @override
  Stream<NetworkKind> get changes => _changes.stream;

  void become(NetworkKind next) => _changes.add(kind = next);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final phone = FakeAudioPlatform();
  final player = AudioPlayerService();

  late Directory root;
  late _Host host;
  late _Network network;
  late AudioLocalDataSource files;
  late AudioRepositoryImpl audio;
  late VerseFetcher fetcher;
  late ListeningRepositoryImpl repository;
  late ListeningService listening;
  late JoinedAudioDataSource joined;
  late AudioCacheKeeper cache;
  var isOn = true;
  var isOpen = true;
  final asked = <int>[];

  Future<bool> agree(int bytes) async {
    asked.add(bytes);
    return true;
  }

  Future<bool> refuse(int bytes) async {
    asked.add(bytes);
    return false;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    root = Directory.systemTemp.createTempSync('listening');
    Directory(p.join(root.path, 'tmp')).createSync();
    messenger.setMockMethodCallHandler(
      pathProvider,
      (call) async => call.method == 'getTemporaryDirectory'
          ? p.join(root.path, 'tmp')
          : root.path,
    );
    isOn = true;
    isOpen = true;
    asked.clear();
    host = _Host();
    for (final surah in const [67, 112]) {
      final name = '$surah'.padLeft(3, '0');
      host.online['basfar/$name.zip'] = _zip(surah, seed: 1);
      host.online['$wolofArchiveId/$name.zip'] = _zip(surah, seed: 900);
    }
    network = _Network();
    final catalog = AudioCatalogDataSource();
    final reciters = ReciterLocalDataSource(
      catalog: catalog,
      isOpen: () => isOpen,
    );
    files = AudioLocalDataSource(
      Dio()..httpClientAdapter = host,
      catalog: catalog,
      isInUse: player.holdsSurah,
      isWholeRequired: () => isOn,
      fetchMissing: (id, surah, {onProgress}) async {
        await fetcher.fetchAll(id, surah, onProgress: onProgress);
        return true;
      },
      onReplacing: (id, surah) => fetcher.forget(id, surah),
      areVoicesClosed: () => !isOpen,
    );
    final prefs = await SharedPreferences.getInstance();
    fetcher = VerseFetcher(
      archives: VerseArchiveDataSource(Dio()..httpClientAdapter = host),
      store: files.files,
      network: network,
      temporary: () async => root,
      isMobileDataAllowed: () =>
          prefs.getBool(ListeningRepositoryImpl.mobileDataKey) ?? false,
      keepersOf: (id, surah) async =>
          await files.isSurahAudioDownloaded(id, surah)
          ? files.keepersOf(id, surah)
          : const {},
      addressOf: files.addressOf,
      isClosed: files.isClosed,
      retryDelays: const [Duration(milliseconds: 20)],
    );
    audio = AudioRepositoryImpl(
      files,
      reciters: reciters,
      joinedDataSource: joined = JoinedAudioDataSource(
        isInUse: player.holdsSurah,
      ),
      receivedVersion: files.receivedVersion,
      wolofReleaser: files.releaseWolof,
    );
    repository = ListeningRepositoryImpl(
      fetcher: fetcher,
      store: files.files,
      files: files,
      audio: audio,
      prefs: prefs,
      isOn: () => isOn,
      cache: cache = AudioCacheKeeper(
        audio: files,
        joined: joined,
        wolofOnly: WolofOnlyAudioDataSource(),
        prefs: prefs,
        isHeld: player.holdsSurah,
        isComing: (id, surah) => fetcher.isComing(id, surah),
        comingBytes: () => fetcher.comingBytes,
        stopComing: (isNeeded) => fetcher.stopUnless(isNeeded),
      ),
    );
    cache.follow(
      verses: player.verseCompleted,
      isStopped: player.currentAudio.map((audio) => audio == null),
    );
    listening = ListeningService(
      player: player,
      repository: repository,
      audio: audio,
      patience: const Duration(milliseconds: 60),
    );
    await catalog.save(
      archivesFromJson([
        for (final (id, content) in const [
          ('basfar', 'arabic'),
          (wolofArchiveId, 'wolof'),
        ])
          {
            'id': id,
            'name': id,
            'arabicName': 'x',
            'content': content,
            'baseUrl': '$_releases/$id',
            'surahs': {
              for (final surah in const [67, 112])
                '$surah': {
                  'bytes': host
                      .online['$id/${'$surah'.padLeft(3, '0')}.zip']!
                      .length,
                  'version': 1,
                },
            },
          },
      ]),
    );
    await player.initialize();
    await player.stop();
    await player.setPlaybackMode(PlaybackMode.off);
    phone.loads.clear();
    phone.files.clear();
    phone.playing = false;
  });

  /// A verse being saved when its download is cancelled is still written: it
  /// must not land in the folder of the next test.
  Future<void> untilNothingIsWritten() async {
    String written() => [
      for (final file in root.listSync(recursive: true))
        '${file.path} ${file.statSync().size}',
    ].join('\n');
    var before = written();
    for (var quiet = 0, i = 0; quiet < 4 && i < 100; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
      final now = written();
      quiet = now == before ? quiet + 1 : 0;
      before = now;
    }
  }

  tearDown(() async {
    await player.stop();
    await listening.dispose();
    await cache.dispose();
    await fetcher.dispose();
    await untilNothingIsWritten();
    messenger.setMockMethodCallHandler(pathProvider, null);
    root.deleteSync(recursive: true);
  });

  Future<void> until(FutureOr<bool> Function() condition) async {
    for (var i = 0; i < 400; i++) {
      if (await condition()) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('Never happened');
  }

  Future<bool> play(
    int surah, {
    int? startAyah,
    Set<int>? ayahs,
    AudioMode? mode,
    AskMobileData? ask,
  }) => listening.playSurah(
    reciterId: 'basfar',
    surahNumber: surah,
    startAyah: startAyah,
    ayahs: ayahs,
    mode: mode,
    ask: ask,
  );

  int? heard() => player.currentPlayingAudio?.verseNumber;
  List<int?> inPlayer() => [
    for (final path in phone.files) SurahFilesStore.ayahOf(p.basename(path)),
  ];
  Future<bool> isWhole(int surah) async =>
      (await repository.completeSurahs('basfar')).contains(surah);

  test('a surah that is not there plays, each verse with its Wolof', () async {
    final completed = <int?>[];
    final following = player.verseCompleted.listen(
      (verse) => completed.add(verse.ayah),
    );
    expect(await play(112), isTrue);
    await until(() => phone.playing && phone.files.length == 4);
    expect(listening.opening.value, isNull);
    expect(heard(), 1);
    expect(inPlayer(), [1, 2, 3, 4]);
    for (final (index, path) in phone.files.indexed) {
      expect(
        File(path).readAsBytesSync(),
        _verse(40, 2 + index) + _verse(40, 901 + index),
      );
    }
    expect(await isWhole(112), isTrue);
    // Kept, but never said to be downloaded: the person did not choose it.
    expect(await files.isSurahAudioDownloaded('basfar', 112), isFalse);
    expect(listening.status.value, isNull);

    for (var i = 0; i < 4; i++) {
      await phone.finish();
      await pumpEventQueue();
    }
    expect(completed, [1, 2, 3, 4]);
    await following.cancel();
  });

  test('once whole, it plays again without any connection', () async {
    await play(112);
    await until(() => isWhole(112));
    await player.stop();
    network.become(NetworkKind.offline);
    host.isUp = false;
    expect(await play(112, startAyah: 3), isTrue);
    await until(() => heard() == 3 && phone.playing);
    expect(phone.files, hasLength(4));
    expect(listening.status.value, isNull);
  });

  test(
    'files deleted by the phone while they are heard are made again',
    () async {
      await play(112);
      await until(() => phone.files.length == 4 && phone.playing);
      await until(() => isWhole(112));
      network.become(NetworkKind.offline);
      host.isUp = false;
      await phone.goTo(2);
      await until(() => heard() == 3);
      final joined = Directory(p.join(root.path, 'tmp', joinedFolder));
      joined.deleteSync(recursive: true);
      phone.loads.clear();
      await phone.fail();
      await until(() => phone.loads.isNotEmpty);
      await until(() => File(phone.heard).existsSync());
      expect(phone.heard, contains(joinedFolder));
      expect(heard(), 3);
      expect(phone.playing, isTrue);

      // A second time for the same verse: it is not tried without end.
      joined.deleteSync(recursive: true);
      phone.loads.clear();
      await phone.fail();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(phone.loads, isEmpty);
    },
  );

  test('without a connection, it stops at the missing verse, says so, and '
      'goes on once it is back', () async {
    await listening.versesOf('basfar', {
      67: {1, 2, 3},
    });
    network.become(NetworkKind.offline);
    host.isUp = false;
    await play(67);
    await until(() => phone.playing && phone.files.isNotEmpty);
    await until(() async {
      if (!player.isWaitingForVerse) await phone.finish();
      await pumpEventQueue();
      // A short wait is possible before, while two voices are joined.
      return heard() == 4 && (listening.status.value?.isWaiting ?? false);
    });
    expect(listening.status.value!.block, FetchBlock.offline);
    expect(player.currentPlayerState, AudioPlayerState.loading);
    expect(await isWhole(67), isFalse);
    // Never read as if it were whole.
    expect(await audio.getAyahAudios('basfar', 67), isEmpty);
    expect(heard(), 4);

    host.isUp = true;
    network.become(NetworkKind.wifi);
    await until(() => !player.isWaitingForVerse && phone.playing);
    expect(heard(), 4);
    await until(() => isWhole(67));
    await until(() => listening.status.value == null);
  });

  test('nothing there and no connection: it says so, the sound that plays '
      'is not stopped', () async {
    await play(112);
    await until(() => isWhole(112));
    network.become(NetworkKind.offline);
    await expectLater(
      play(67),
      throwsA(
        isA<FetchException>().having((e) => e.block, 'b', FetchBlock.offline),
      ),
    );
    expect(player.currentPlayingAudio!.surahNumber, 112);
    expect(listening.opening.value, isNull);
  });

  group('on mobile data', () {
    setUp(() => network.kind = NetworkKind.mobile);

    test('the weight of both voices is asked about, once', () async {
      expect(await play(112, ask: agree), isTrue);
      expect(asked.single, 2 * 4 * 40 * fakeMp3FrameSize);
      await until(() => isWhole(112));
      expect(repository.isMobileDataAllowed, isTrue);
      expect(await play(67, ask: agree), isTrue);
      expect(asked, hasLength(1));
    });

    test('refused, nothing comes and nothing plays', () async {
      expect(await play(112, ask: refuse), isFalse);
      await pumpEventQueue();
      final sent = host.sent;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(host.sent, sent);
      expect(player.currentPlayingAudio, isNull);
      expect(repository.isMobileDataAllowed, isFalse);
    });

    test('agreed to while listening, the rest comes', () async {
      network.kind = NetworkKind.wifi;
      await listening.versesOf('basfar', {
        67: {1, 2},
      });
      network.kind = NetworkKind.mobile;
      expect(await play(67, ask: refuse), isTrue);
      await until(() => listening.status.value?.block == FetchBlock.mobileData);
      expect(listening.status.value!.missingBytes, greaterThan(0));
      await until(() => phone.files.length == 2);
      await listening.acceptMobileData();
      await until(() => isWhole(67));
      await until(() => phone.files.length == 30);
    });
  });

  test('verses alone are fetched without their surah', () async {
    final verses = await listening.versesOf('basfar', {
      67: {5, 6},
      112: {2},
    });
    expect(
      [for (final verse in verses!) (verse.surahNumber, verse.ayahNumber)],
      [(67, 5), (67, 6), (112, 2)],
    );
    expect(await isWhole(112), isFalse);
    expect(
      [
        for (final verse in await repository.versesThere('basfar', 67))
          verse.ayahNumber,
      ],
      [5, 6],
    );
  });

  test('a verse that cannot come is given up after a while', () async {
    host.isUp = false;
    await expectLater(
      listening.versesOf('basfar', {
        67: {5},
      }),
      throwsA(isA<FetchException>()),
    );
  });

  test('a passage plays its verses only, again and again', () async {
    await player.setPlaybackMode(PlaybackMode.repeatOne);
    expect(await play(67, ayahs: {4, 5}), isTrue);
    await until(() => phone.files.length == 2);
    expect(inPlayer(), [4, 5]);
    expect(player.isPlayingRange, isTrue);
    for (var i = 0; i < 2; i++) {
      await phone.finish();
      await pumpEventQueue();
    }
    await until(() => heard() == 4 && phone.playing);
    expect(await isWhole(67), isFalse);
  });

  test('of two surahs asked for together, the last one plays', () async {
    final first = play(67);
    final second = play(112);
    expect(await first, isFalse);
    expect(await second, isTrue);
    await until(() => phone.files.length == 4);
    expect(player.currentPlayingAudio!.surahNumber, 112);
  });

  test('« Télécharger » while listening adds to what is there', () async {
    await listening.versesOf('basfar', {
      67: {for (var ayah = 1; ayah <= 10; ayah++) ayah},
    });
    unawaited(play(67));
    await until(() => phone.playing);
    await audio.downloadSurahAudio('basfar', 67);
    await audio.downloadSurahAudio(wolofArchiveId, 67);
    expect(await files.isSurahAudioDownloaded('basfar', 67), isTrue);
    final manifest = await files.files.read('basfar', 67);
    expect(manifest!.isComplete, isTrue);
    expect(manifest.keepFor, isNotEmpty);
    // No verse came twice.
    final verses =
        host.online['basfar/067.zip']!.length +
        host.online['$wolofArchiveId/067.zip']!.length;
    expect(host.sent, lessThan(verses * 1.35));
    expect(phone.playing, isTrue);
  });

  test('the setting changes: the verse starts again in the new way', () async {
    await play(112, mode: AudioMode.arabicOnly);
    await until(() => phone.files.length == 4);
    await phone.goTo(2);
    await pumpEventQueue();
    await player.pause();
    expect(File(phone.files.first).lengthSync(), 40 * fakeMp3FrameSize);

    await listening.reload((id, surah) => audio.getAyahAudios(id, surah));
    await until(
      () => phone.files.length == 2 && phone.files.first.contains(joinedFolder),
    );
    await until(() => isPausedAt(player, 3));
    expect(inPlayer(), [3, 4]);
    expect(File(phone.files.first).lengthSync(), 80 * fakeMp3FrameSize);
    expect(phone.playing, isFalse);
  });

  test(
    'without room, the former surah goes while the next one comes',
    () async {
      await play(67);
      await until(() => isWhole(67));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(AudioCacheKeeper.limitKey, 0);
      // Nothing of what is heard goes, even without any room.
      await cache.makeRoom();
      expect(await isWhole(67), isTrue);

      expect(await play(112), isTrue);
      await until(() => isWhole(112));
      await until(() => phone.playing && phone.files.length == 4);
      expect(heard(), 1);
      // It was still held when the next one was asked for.
      await phone.finish();
      await until(() async => !await isWhole(67));
      expect(await isWhole(112), isTrue);
      for (final path in phone.files) {
        expect(File(path).existsSync(), isTrue);
      }
    },
  );

  test('« Vider » while a surah comes stops neither of them', () async {
    unawaited(play(67));
    await until(() => phone.playing);
    await cache.clear();
    await until(() => isWhole(67));
    await until(() => phone.files.length == 30);
    for (final path in phone.files) {
      expect(File(path).existsSync(), isTrue);
    }
  });

  Matcher blockedBy(FetchBlock block) =>
      throwsA(isA<FetchException>().having((e) => e.block, 'block', block));

  test(
    'a voice no longer offered: what is there plays, nothing comes',
    () async {
      await play(112);
      await until(() => isWhole(112));
      await player.stop();
      isOpen = false;
      final sent = host.sent;
      expect(await play(112), isTrue);
      await until(() => phone.playing);
      expect(host.sent, sent);
      await expectLater(play(67), blockedBy(FetchBlock.closed));
      network.become(NetworkKind.offline);
      await expectLater(play(67), blockedBy(FetchBlock.closed));

      // Offered again: as if nothing had happened.
      network.become(NetworkKind.wifi);
      isOpen = true;
      expect(await play(67), isTrue);
    },
  );

  test('only what was heard is a choice of reciter', () async {
    Future<String?> saved() async => (await SharedPreferences.getInstance())
        .getString('selected_reciter_id');
    network.become(NetworkKind.offline);
    await expectLater(play(112), blockedBy(FetchBlock.offline));
    expect(await saved(), isNull);
    network.become(NetworkKind.wifi);
    await play(112);
    expect(await saved(), 'basfar');
  });

  test('closed, a surah begun plays what is there, then says it', () async {
    await listening.versesOf('basfar', {
      67: {1, 2, 3},
    });
    isOpen = false;
    expect(await play(67, startAyah: 1), isTrue);
    await until(() => phone.files.length == 3);
    await until(() => listening.status.value?.block == FetchBlock.closed);
    expect(phone.playing, isTrue);
    expect(inPlayer(), [1, 2, 3]);
  });

  test('the Wolof of a closed voice still comes', () async {
    await play(112, mode: AudioMode.arabicOnly);
    await until(
      () => files.files.read('basfar', 112).then((m) => m!.isComplete),
    );
    await player.stop();
    isOpen = false;
    expect(await play(112), isTrue);
    await until(() => isWhole(112));
  });

  test('Imam Sarr in Wolof is heard from his own files', () async {
    expect(
      await listening.playSurah(reciterId: wolofArchiveId, surahNumber: 112),
      isTrue,
    );
    await until(() => phone.playing && phone.files.length == 4);
    for (final path in phone.files) {
      expect(path, contains('/$wolofArchiveId/112/'));
      expect(File(path).existsSync(), isTrue);
    }
    expect(player.currentPlayingAudio!.mode, AudioMode.wolofOnly);
  });

  test('closed from a distance, only whole surahs are given', () async {
    isOn = false;
    expect(listening.isOn, isFalse);
    expect(await listening.completeSurahs('basfar'), isEmpty);
    expect(await audio.getAyahAudios('basfar', 67), isA<List<AyahAudio>>());
  });
}

bool isPausedAt(AudioPlayerService player, int ayah) =>
    player.currentPlayingAudio?.verseNumber == ayah &&
    player.currentPlayerState == AudioPlayerState.paused;
