import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/data/datasources/audio_catalog_data_source.dart';
import 'package:wolof_quran/data/datasources/audio_local_data_source.dart';
import 'package:wolof_quran/data/datasources/joined_audio_data_source.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_cache.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_client.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_verse_source.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_recitations.dart';
import 'package:wolof_quran/data/datasources/recitation_keeper.dart';
import 'package:wolof_quran/data/datasources/recitation_service_data_source.dart';

import '../../../support/quiz/test_database.dart';

const _site = 'https://mirrors.quranicaudio.com/everyayah/Husary_64kbps';

class _Internet implements HttpClientAdapter {
  bool isUp = true;
  Map<String, Object?> husary = {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (!isUp) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    if (options.method == 'HEAD') return ResponseBody.fromBytes(const [], 200);
    return ResponseBody.fromString(
      jsonEncode({
        'version': 1,
        'voices': [
          {
            'id': 'husary',
            'state': 'ok',
            'keep_for_s': 604800,
            'url': '$_site/{sss}{aaa}.mp3',
            'missing': const <String>[],
            'other_urls': const <String, String>{},
            ...husary,
          },
        ],
      }),
      200,
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Sends a verse once [before] is done.
class _LastVerse implements HttpClientAdapter {
  _LastVerse(this.before);

  final Future<void> Function() before;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await before();
    return ResponseBody.fromBytes(
      const [0xff, 0xfb, 0x90, 0x64],
      200,
      headers: {
        Headers.contentTypeHeader: ['audio/mpeg'],
        Headers.contentLengthHeader: ['4'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// The quiz follows the rules of `recitation_keeper_test.dart`, with a voice
/// that the catalogue may not have yet.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late TestDatabase database;
  late Directory root;
  late _Internet internet;
  late RecitationServiceDataSource service;
  late RecitationKeeper keeper;
  late QuizRecitations recitations;
  late QuizAudioCache cache;
  late DateTime now;
  late Set<int> chosenJuz;
  late int fetched;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    root = Directory.systemTemp.createTempSync('quiz_recitations');
    messenger.setMockMethodCallHandler(pathProvider, (_) async => root.path);
    database = await TestDatabase.open();
    now = DateTime(2026, 12, 28, 12);
    internet = _Internet();
    chosenJuz = {};
    fetched = 0;
    final dio = Dio()..httpClientAdapter = internet;
    service = RecitationServiceDataSource(
      dio: dio,
      prefs: prefs,
      now: () => now,
      patience: const Duration(seconds: 2),
    );
    final catalog = AudioCatalogDataSource(
      isRemoved: (id) => service.isRemoved(id),
      removals: service.removals,
    );
    keeper = RecitationKeeper(
      audio: AudioLocalDataSource(dio, catalog: catalog, now: () => now),
      joined: JoinedAudioDataSource(),
      catalog: catalog,
      service: service,
      prefs: prefs,
      isInUse: (_, _) => false,
      removeDownload: (_, _) async {},
      fetchAgain: (_, _) async {},
      selectedReciter: () async => 'imamsarr',
      now: () => now,
    );
    recitations = QuizRecitations(
      keeper: keeper,
      service: service,
      catalog: catalog,
      chosenJuz: () async => chosenJuz,
    );
    cache = QuizAudioCache(
      database: database.db,
      directory: Directory('${root.path}/quiz'),
      isAllowed: recitations.isAllowed,
      now: () => now,
    );
    recitations
      ..cache = cache
      ..fetchChosen = () async => fetched++;
    await keeper.add(recitations);
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(pathProvider, null);
    await database.dispose();
    root.deleteSync(recursive: true);
  });

  QuizAudioKey key(int surah, int ayah, [String reciterId = 'husary']) =>
      QuizAudioKey(
        reciterId: reciterId,
        bitrateKbps: reciterId == 'husary' ? 64 : 32,
        surah: surah,
        ayah: ayah,
      );

  const mp3 = QuizAudioDownload(
    bytes: [0xff, 0xfb, 0x90, 0x64],
    contentType: 'audio/mpeg',
    declaredLength: 4,
  );

  Future<void> hear(int surah, int ayah) async => cache.store(
    key(surah, ayah),
    mp3,
    source: (await recitations.addressOf(surah, ayah))!,
  );

  /// What is left, without asking anything of the rules.
  Future<Set<String>> onPhone() async =>
      (await cache.entries(reciterId: 'husary', bitrateKbps: 64)).keys.toSet();

  test('the address, before our server and the catalogue said one', () async {
    expect(await recitations.addressOf(2, 255), '$_site/002255.mp3');
  });

  test('a verse heard goes after seven days, a chosen juz stays', () async {
    chosenJuz = {30};
    await hear(36, 1);
    await hear(78, 1);
    now = now.add(const Duration(days: 6));
    await keeper.check();
    expect(await onPhone(), {'36:1', '78:1'});

    now = now.add(const Duration(days: 2));
    await keeper.check();
    expect(await onPhone(), {'78:1'});
    expect(
      Directory('${root.path}/quiz').listSync().single.path,
      endsWith(key(78, 1).fileName),
    );
    expect(fetched, 0);
  });

  test('an old verse is not played, even without the app opened', () async {
    await hear(36, 1);
    now = now.add(const Duration(days: 8));
    expect(await cache.find(key(36, 1)), isNull);
    expect(await onPhone(), isEmpty);
  });

  test('a verse that comes again during the sweep stays', () async {
    await hear(36, 1);
    now = now.add(const Duration(days: 8));
    var isFirst = true;
    final sweeping = QuizAudioCache(
      database: database.db,
      directory: cache.directory,
      now: () => now,
      isAllowed: (entry) async {
        if (isFirst) {
          isFirst = false;
          await hear(36, 1);
        }
        return recitations.isAllowed(entry);
      },
    );
    expect(await sweeping.sweep(), isEmpty);
    expect(await cache.find(key(36, 1)), isNotNull);
  });

  test('« Garder », answered for the app, is enough', () async {
    await keeper.setKeepsListened(true);
    await hear(36, 1);
    now = now.add(const Duration(days: 20));
    expect(await cache.find(key(36, 1)), isNotNull);
    await keeper.setKeepsListened(false);
    expect(await onPhone(), isEmpty);
  });

  test('offline, what is kept is still heard', () async {
    chosenJuz = {30};
    await hear(78, 1);
    internet.isUp = false;
    now = now.add(const Duration(days: 40));
    expect(await cache.find(key(78, 1)), isNotNull);
  });

  test('a verse taken away goes; one with a new address comes back', () async {
    chosenJuz = {30};
    await hear(78, 1);
    await hear(78, 2);
    await hear(78, 3);
    internet.husary = {
      'missing': ['78:1'],
    };
    await service.ask();
    await keeper.sweep();
    expect(await onPhone(), {'78:2', '78:3'});
    expect(await recitations.addressOf(78, 1), isNull);
    expect(fetched, 0);

    internet.husary = {
      'other_urls': {'78:2': '$_site/078002-bis.mp3'},
    };
    await service.ask();
    await keeper.sweep();
    expect(await onPhone(), {'78:3'});
    expect(fetched, 1);
  });

  test('a voice taken away leaves nothing, and is not asked for', () async {
    chosenJuz = {30};
    await keeper.setKeepsListened(true);
    await hear(78, 1);
    await hear(36, 1);
    internet.husary = {'state': 'removed'};
    await service.ask();
    await keeper.sweep();
    expect(await onPhone(), isEmpty);
    expect(await recitations.addressOf(78, 1), isNull);
    expect(fetched, 0);
  });

  test('nor does a verse that was on its way', () async {
    final verses = QuizAudioVerseSource(
      client: QuizAudioDownloadClient(
        dio: Dio()
          ..httpClientAdapter = _LastVerse(() async {
            internet.husary = {'state': 'removed'};
            await service.ask();
            await keeper.sweep();
          }),
      ),
      cache: cache,
      reciterId: 'husary',
      bitrateKbps: 64,
      addressOf: recitations.addressOf,
      expectedBytes: const {},
    );
    expect(await verses.verse(36, 1), isNull);
    expect(await onPhone(), isEmpty);
  });

  test('the files of the former voice go', () async {
    await cache.store(key(1, 1, 'basfar'), mp3, source: 'everyayah');
    await keeper.check();
    expect(await cache.isEmpty(), isTrue);
  });

  test('the sizes: those of the content, else about', () {
    expect(
      QuizRecitations.sizesIn(const {
        'tailles_husary': {'1:1': 42003},
        'tailles_basfar_32': {'1:1': 24320},
      }),
      {'1:1': 42003},
    );
    expect(
      QuizRecitations.sizesIn(const {
        'tailles_basfar_32': {'1:1': 1000},
      }),
      {'1:1': 2700},
    );
  });

  test('the juz of the content are those of the rules', () {
    final lots =
        jsonDecode(File('docs/quiz/audio/lots.json').readAsStringSync())
            as List;
    final sizes =
        jsonDecode(
              File('docs/quiz/audio/husary-tailles.json').readAsStringSync(),
            )
            as Map;
    expect(sizes, hasLength(6236));
    var verses = 0;
    for (final lot in lots.cast<Map<String, dynamic>>()) {
      final id = lot['id'] as String;
      if (!id.startsWith('juz-')) continue;
      for (final ref in (lot['refs'] as List).cast<String>()) {
        final [surah, ayah] = ref.split(':').map(int.parse).toList();
        expect(quran.getJuzNumber(surah, ayah), int.parse(id.substring(4)));
        verses++;
      }
    }
    expect(verses, 6236);
  });
}
