import 'dart:async';
import 'dart:collection';

import 'package:dio/dio.dart';

class QuizAudioDownload {
  const QuizAudioDownload({
    required this.bytes,
    required this.contentType,
    required this.declaredLength,
  });

  final List<int> bytes;
  final String? contentType;
  final int? declaredLength;
}

class _Waiter {
  final Completer<void> ready = Completer<void>();
  bool granted = false;
}

/// One Dio instance keeps connections alive across verse requests.
class QuizAudioDownloadClient {
  QuizAudioDownloadClient({
    Dio? dio,
    this.maxParallel = 4,
    Future<void> Function(Duration)? delay,
  }) : assert(maxParallel > 0),
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 30),
             ),
           ),
       _delay = delay ?? Future.delayed;

  final Dio _dio;
  final int maxParallel;
  final Future<void> Function(Duration) _delay;
  final Queue<_Waiter> _waiting = Queue<_Waiter>();
  int _active = 0;

  Future<QuizAudioDownload> download(
    Uri uri, {
    CancelToken? cancelToken,
  }) async {
    if (uri.scheme != 'https') {
      throw ArgumentError.value(uri, 'uri', 'HTTPS is required');
    }
    await _acquire(cancelToken);
    try {
      for (var attempt = 1; attempt <= 3; attempt++) {
        if (cancelToken?.isCancelled ?? false) {
          throw StateError('Download cancelled');
        }
        try {
          final response = await _dio.get<List<int>>(
            uri.toString(),
            cancelToken: cancelToken,
            options: Options(responseType: ResponseType.bytes),
          );
          final bytes = response.data;
          if (response.statusCode != 200 || bytes == null) {
            throw StateError('Invalid audio response');
          }
          return QuizAudioDownload(
            bytes: bytes,
            contentType: response.headers.value(Headers.contentTypeHeader),
            declaredLength: int.tryParse(
              response.headers.value(Headers.contentLengthHeader) ?? '',
            ),
          );
        } on DioException catch (error) {
          if (CancelToken.isCancel(error) ||
              attempt == 3 ||
              !_isTransient(error)) {
            rethrow;
          }
          await _delay(Duration(milliseconds: 250 * (1 << (attempt - 1))));
        }
      }
      throw StateError('Unreachable retry state');
    } finally {
      _release();
    }
  }

  bool _isTransient(DioException error) {
    final status = error.response?.statusCode;
    return status == null || status >= 500 || status == 429;
  }

  Future<void> _acquire(CancelToken? cancelToken) async {
    if (cancelToken?.isCancelled ?? false) {
      throw StateError('Download cancelled');
    }
    if (_active < maxParallel) {
      _active++;
      return;
    }
    final waiter = _Waiter();
    _waiting.add(waiter);
    if (cancelToken == null) {
      await waiter.ready.future;
      return;
    }
    await Future.any<void>([
      waiter.ready.future,
      cancelToken.whenCancel.then((_) {}),
    ]);
    if (cancelToken.isCancelled) {
      if (waiter.granted) {
        _release();
      } else {
        _waiting.remove(waiter);
      }
      throw StateError('Download cancelled');
    }
  }

  void _release() {
    if (_waiting.isEmpty) {
      _active--;
      return;
    }
    final next = _waiting.removeFirst();
    next.granted = true;
    next.ready.complete();
  }

  void close() => _dio.close();
}
