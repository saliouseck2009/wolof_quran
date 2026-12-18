import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_cache.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_client.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_verse_source.dart';

import '../../../support/quiz/test_database.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final ResponseBody Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => respond(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _response(int status, {bool valid = true}) =>
    ResponseBody.fromBytes(
      valid ? [0xff, 0xfb, 0x90, 0x64] : [60, 104, 116, 109],
      status,
      headers: {
        Headers.contentTypeHeader: [valid ? 'audio/mpeg' : 'text/html'],
        Headers.contentLengthHeader: ['4'],
      },
    );

void main() {
  test('global verse numbering covers all 6236 verses', () {
    expect(globalVerseNumber(1, 1), 1);
    expect(globalVerseNumber(2, 1), 8);
    expect(globalVerseNumber(114, 6), 6236);
    var expected = 0;
    for (var surah = 1; surah <= 114; surah++) {
      for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) {
        expect(globalVerseNumber(surah, ayah), ++expected);
      }
    }
    expect(expected, 6236);
  });

  test('uses fallback after invalid primary and caches the result', () async {
    final db = await TestDatabase.open();
    final dir = await Directory.systemTemp.createTemp('quiz_audio_source');
    addTearDown(() async {
      await db.dispose();
      await dir.delete(recursive: true);
    });
    final urls = <String>[];
    final dio = Dio()
      ..httpClientAdapter = _Adapter((options) {
        urls.add(options.uri.toString());
        return _response(200, valid: urls.length != 1);
      });
    final client = QuizAudioDownloadClient(dio: dio);
    final source = QuizAudioVerseSource(
      client: client,
      cache: QuizAudioCache(database: db.db, directory: dir),
      reciterId: 'basfar',
      bitrateKbps: 32,
      primaryUrl: 'https://everyayah.test/{SSSAAA}.mp3',
      fallbackUrl: 'https://islamic.test/{N}.mp3',
      expectedBytes: {'2:1': 4},
    );
    final first = await source.verse(2, 1);
    expect(first, isNotNull);
    expect(urls, [
      'https://everyayah.test/002001.mp3',
      'https://islamic.test/8.mp3',
    ]);
    expect((await source.verse(2, 1))?.path, first?.path);
    expect(urls, hasLength(2));
    client.close();
  });

  test('two failed sources leave a verse unavailable', () async {
    final db = await TestDatabase.open();
    final dir = await Directory.systemTemp.createTemp('quiz_audio_missing');
    addTearDown(() async {
      await db.dispose();
      await dir.delete(recursive: true);
    });
    var calls = 0;
    final dio = Dio()
      ..httpClientAdapter = _Adapter((_) {
        calls++;
        return _response(404);
      });
    final client = QuizAudioDownloadClient(dio: dio);
    final source = QuizAudioVerseSource(
      client: client,
      cache: QuizAudioCache(database: db.db, directory: dir),
      reciterId: 'basfar',
      bitrateKbps: 32,
      primaryUrl: 'https://everyayah.test/{SSSAAA}.mp3',
      fallbackUrl: 'https://islamic.test/{N}.mp3',
      expectedBytes: {'1:1': 4},
    );
    expect(await source.verse(1, 1), isNull);
    expect(calls, 2);
    client.close();
  });

  test('excerpt contains only the requested verses in order', () async {
    final db = await TestDatabase.open();
    final dir = await Directory.systemTemp.createTemp('quiz_audio_excerpt');
    addTearDown(() async {
      await db.dispose();
      await dir.delete(recursive: true);
    });
    final urls = <String>[];
    final dio = Dio()
      ..httpClientAdapter = _Adapter((options) {
        urls.add(options.uri.toString());
        return _response(200);
      });
    final client = QuizAudioDownloadClient(dio: dio);
    final source = QuizAudioVerseSource(
      client: client,
      cache: QuizAudioCache(database: db.db, directory: dir),
      reciterId: 'basfar',
      bitrateKbps: 32,
      primaryUrl: 'https://everyayah.test/{SSSAAA}.mp3',
      fallbackUrl: 'https://islamic.test/{N}.mp3',
      expectedBytes: {'2:1': 4, '2:2': 4},
    );
    final files = await source.excerpt(2, 1, 2);
    expect(files, hasLength(2));
    expect(files!.map((file) => file.path), [
      contains('basfar_32_2_1.mp3'),
      contains('basfar_32_2_2.mp3'),
    ]);
    expect(urls, [
      'https://everyayah.test/002001.mp3',
      'https://everyayah.test/002002.mp3',
    ]);
    client.close();
  });

  group('recette D3, network faults', () {
    late TestDatabase db;
    late Directory dir;

    setUp(() async {
      db = await TestDatabase.open();
      dir = await Directory.systemTemp.createTemp('quiz_audio_faults');
    });

    tearDown(() async {
      await db.dispose();
      await dir.delete(recursive: true);
    });

    QuizAudioVerseSource sourceWith(
      QuizAudioDownloadClient client, {
      Map<String, int> expected = const {'1:1': 4},
    }) => QuizAudioVerseSource(
      client: client,
      cache: QuizAudioCache(database: db.db, directory: dir),
      reciterId: 'basfar',
      bitrateKbps: 32,
      primaryUrl: 'https://everyayah.test/{SSSAAA}.mp3',
      fallbackUrl: 'https://islamic.test/{N}.mp3',
      expectedBytes: expected,
    );

    test('EveryAyah down: three tries, then Islamic Network', () async {
      final urls = <String>[];
      final dio = Dio()
        ..httpClientAdapter = _Adapter((options) {
          urls.add(options.uri.host);
          if (options.uri.host == 'everyayah.test') {
            throw DioException.connectionError(
              requestOptions: options,
              reason: 'Connection refused',
            );
          }
          return _response(200);
        });
      final client = QuizAudioDownloadClient(dio: dio, delay: (_) async {});
      expect(await sourceWith(client).verse(1, 1), isNotNull);
      expect(urls, [
        'everyayah.test',
        'everyayah.test',
        'everyayah.test',
        'islamic.test',
      ]);
      client.close();
    });

    test('a truncated file is refused from both sources and never '
        'cached', () async {
      final urls = <String>[];
      final dio = Dio()
        ..httpClientAdapter = _Adapter((options) {
          urls.add(options.uri.host);
          // Two bytes arrive while the server announces four.
          return ResponseBody.fromBytes(
            [0xff, 0xfb],
            200,
            headers: {
              Headers.contentTypeHeader: ['audio/mpeg'],
              Headers.contentLengthHeader: ['4'],
            },
          );
        });
      final client = QuizAudioDownloadClient(dio: dio);
      final source = sourceWith(client);
      expect(await source.verse(1, 1), isNull);
      expect(urls, ['everyayah.test', 'islamic.test']);
      expect(await source.cache.usedBytes(), 0);
      expect(dir.listSync().whereType<File>(), isEmpty);
      client.close();
    });

    test('a truncated cached file is downloaded again', () async {
      var calls = 0;
      final dio = Dio()
        ..httpClientAdapter = _Adapter((_) {
          calls++;
          return _response(200);
        });
      final client = QuizAudioDownloadClient(dio: dio);
      final source = sourceWith(client);
      final file = await source.verse(1, 1);
      await file!.writeAsBytes([0xff, 0xfb]);
      expect((await source.verse(1, 1))!.lengthSync(), 4);
      expect(calls, 2);
      client.close();
    });
  });
}
