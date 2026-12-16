import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import 'quiz_content_exception.dart';

/// Where the quiz content is read from: the hosted folder, or a local copy
/// of `docs/quiz/dist/` in tests. Paths are relative to the folder that
/// holds `manifest.json`, such as `packs/recits-….json.gz`.
abstract class QuizContentSource {
  /// The raw bytes of [relativePath]. Throws [QuizContentException].
  Future<List<int>> read(String relativePath);

  /// Reads [relativePath] unless it is unchanged since the read that
  /// returned [etag]. Sources without validators always read the bytes.
  Future<QuizContentResponse> readIfChanged(
    String relativePath, {
    String? etag,
  }) async => QuizContentResponse(await read(relativePath));
}

/// The bytes of a conditional read, or none when the file did not change.
class QuizContentResponse {
  /// Null when the server answered that the file did not change.
  final List<int>? bytes;

  /// Validator to send with the next read of the same file.
  final String? etag;

  const QuizContentResponse(this.bytes, {this.etag});

  const QuizContentResponse.notModified({this.etag}) : bytes = null;

  bool get notModified => bytes == null;
}

/// Reads the hosted content over HTTPS.
class HttpQuizContentSource extends QuizContentSource {
  final Dio _dio;
  final String _baseUrl;

  HttpQuizContentSource({required Dio dio, required String baseUrl})
    : _dio = dio,
      _baseUrl = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';

  @override
  Future<List<int>> read(String relativePath) async =>
      (await readIfChanged(relativePath)).bytes!;

  @override
  Future<QuizContentResponse> readIfChanged(
    String relativePath, {
    String? etag,
  }) async {
    final url = '$_baseUrl$relativePath';
    try {
      final response = await _dio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 30),
          headers: {if (etag != null) 'If-None-Match': etag},
          validateStatus: (status) =>
              status != null &&
              (status >= 200 && status < 300 || status == 304),
        ),
      );
      final newEtag = response.headers.value('etag');
      if (response.statusCode == 304) {
        return QuizContentResponse.notModified(etag: newEtag ?? etag);
      }
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw QuizContentException('Empty response for $relativePath');
      }
      return QuizContentResponse(data, etag: newEtag);
    } on DioException catch (e) {
      throw QuizContentException(
        'Could not download $relativePath',
        e.message ?? e.type,
      );
    }
  }
}

/// Reads a local copy of the content folder.
class FileQuizContentSource extends QuizContentSource {
  final Directory _root;

  FileQuizContentSource(this._root);

  @override
  Future<List<int>> read(String relativePath) async {
    final file = File(p.join(_root.path, relativePath));
    try {
      return await file.readAsBytes();
    } on FileSystemException catch (e) {
      throw QuizContentException('Could not read $relativePath', e.message);
    }
  }
}
