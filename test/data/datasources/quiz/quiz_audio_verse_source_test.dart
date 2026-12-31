import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_cache.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_client.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_verse_source.dart';

import '../../../support/quiz/test_database.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final FutureOr<ResponseBody> Function(RequestOptions) respond;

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

Future<String?> _addressOf(int surah, int ayah) async =>
    'https://recitation.test/${'$surah'.padLeft(3, '0')}'
    '${'$ayah'.padLeft(3, '0')}.mp3';

void main() {
  test('asks once, then plays the file of the phone', () async {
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
        return _response(200);
      });
    final client = QuizAudioDownloadClient(dio: dio);
    final source = QuizAudioVerseSource(
      client: client,
      cache: QuizAudioCache(database: db.db, directory: dir),
      reciterId: 'husary',
      bitrateKbps: 64,
      addressOf: _addressOf,
      expectedBytes: const {},
    );
    final first = await source.verse(2, 1);
    expect(first, isNotNull);
    expect((await source.verse(2, 1))?.path, first?.path);
    expect(urls, ['https://recitation.test/002001.mp3']);
    client.close();
  });

  test('a verse that was taken away is not asked for', () async {
    final db = await TestDatabase.open();
    final dir = await Directory.systemTemp.createTemp('quiz_audio_gone');
    addTearDown(() async {
      await db.dispose();
      await dir.delete(recursive: true);
    });
    final client = QuizAudioDownloadClient(
      dio: Dio()..httpClientAdapter = _Adapter((_) => fail('asked')),
    );
    final source = QuizAudioVerseSource(
      client: client,
      cache: QuizAudioCache(database: db.db, directory: dir),
      reciterId: 'husary',
      bitrateKbps: 64,
      addressOf: (_, _) async => null,
      expectedBytes: const {},
    );
    expect(await source.verse(2, 1), isNull);
    client.close();
  });

  test(
    'a verse on its way does not come back once the cache is emptied',
    () async {
      final db = await TestDatabase.open();
      final dir = await Directory.systemTemp.createTemp('quiz_audio_cleared');
      addTearDown(() async {
        await db.dispose();
        if (await dir.exists()) await dir.delete(recursive: true);
      });
      final asked = Completer<void>();
      final arrival = Completer<void>();
      final client = QuizAudioDownloadClient(
        dio: Dio()
          ..httpClientAdapter = _Adapter((_) async {
            if (!asked.isCompleted) asked.complete();
            await arrival.future;
            return _response(200);
          }),
      );
      final cache = QuizAudioCache(database: db.db, directory: dir);
      final source = QuizAudioVerseSource(
        client: client,
        cache: cache,
        reciterId: 'husary',
        bitrateKbps: 64,
        addressOf: _addressOf,
        expectedBytes: const {},
      );
      final onItsWay = source.verse(1, 1);
      await asked.future;
      await cache.clear();
      arrival.complete();

      expect(await onItsWay, isNull);
      expect(await cache.usedBytes(), 0);
      expect(await source.verse(1, 1), isNotNull);
      client.close();
    },
  );

  test('no other site is tried when the address fails', () async {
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
      reciterId: 'husary',
      bitrateKbps: 64,
      addressOf: _addressOf,
      expectedBytes: {'1:1': 4},
    );
    expect(await source.verse(1, 1), isNull);
    expect(calls, 1);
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
      reciterId: 'husary',
      bitrateKbps: 64,
      addressOf: _addressOf,
      expectedBytes: {'2:1': 4, '2:2': 4},
    );
    final files = await source.excerpt(2, 1, 2);
    expect(files, hasLength(2));
    expect(files!.map((file) => file.path), [
      contains('husary_64_2_1.mp3'),
      contains('husary_64_2_2.mp3'),
    ]);
    expect(urls, [
      'https://recitation.test/002001.mp3',
      'https://recitation.test/002002.mp3',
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
      reciterId: 'husary',
      bitrateKbps: 64,
      addressOf: _addressOf,
      expectedBytes: expected,
    );

    test('the site is down: three tries, then nothing', () async {
      final urls = <String>[];
      final dio = Dio()
        ..httpClientAdapter = _Adapter((options) {
          urls.add(options.uri.host);
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'Connection refused',
          );
        });
      final client = QuizAudioDownloadClient(dio: dio, delay: (_) async {});
      expect(await sourceWith(client).verse(1, 1), isNull);
      expect(urls, ['recitation.test', 'recitation.test', 'recitation.test']);
      client.close();
    });

    test('a truncated file is refused and never cached'
        '', () async {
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
      expect(urls, ['recitation.test']);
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
