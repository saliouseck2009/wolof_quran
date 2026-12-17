import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_client.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final Future<ResponseBody> Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => respond(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _audio([int status = 200]) => ResponseBody.fromBytes(
  [0xff, 0xfb, 0x90, 0x64],
  status,
  headers: {
    Headers.contentTypeHeader: ['audio/mpeg'],
    Headers.contentLengthHeader: ['4'],
  },
);

void main() {
  test('retries a transient response with increasing delays', () async {
    var calls = 0;
    final delays = <Duration>[];
    final dio = Dio()
      ..httpClientAdapter = _Adapter((_) async {
        calls++;
        return _audio(calls < 3 ? 503 : 200);
      });
    final client = QuizAudioDownloadClient(
      dio: dio,
      delay: (duration) async => delays.add(duration),
    );

    final result = await client.download(
      Uri.parse('https://example.org/1.mp3'),
    );
    expect(result.bytes, [0xff, 0xfb, 0x90, 0x64]);
    expect(result.contentType, 'audio/mpeg');
    expect(result.declaredLength, 4);
    expect(calls, 3);
    expect(delays, [
      const Duration(milliseconds: 250),
      const Duration(milliseconds: 500),
    ]);
    client.close();
  });

  test('never exceeds the configured parallelism', () async {
    final gates = <Completer<void>>[];
    var active = 0;
    var maximum = 0;
    final dio = Dio()
      ..httpClientAdapter = _Adapter((_) async {
        active++;
        if (active > maximum) maximum = active;
        final gate = Completer<void>();
        gates.add(gate);
        await gate.future;
        active--;
        return _audio();
      });
    final client = QuizAudioDownloadClient(dio: dio, maxParallel: 2);
    final futures = [
      for (var i = 0; i < 5; i++)
        client.download(Uri.parse('https://example.org/$i.mp3')),
    ];
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(gates.length, 2);
    for (var i = 0; i < 5; i++) {
      gates[i].complete();
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await Future.wait(futures);
    expect(maximum, 2);
    client.close();
  });

  test('cancels a queued request without fetching it', () async {
    final gate = Completer<void>();
    var calls = 0;
    final dio = Dio()
      ..httpClientAdapter = _Adapter((_) async {
        calls++;
        if (calls == 1) await gate.future;
        return _audio();
      });
    final client = QuizAudioDownloadClient(dio: dio, maxParallel: 1);
    final first = client.download(Uri.parse('https://example.org/1.mp3'));
    final token = CancelToken();
    final second = client.download(
      Uri.parse('https://example.org/2.mp3'),
      cancelToken: token,
    );
    token.cancel();
    await expectLater(second, throwsStateError);
    gate.complete();
    await first;
    expect(calls, 1);
    client.close();
  });
}
