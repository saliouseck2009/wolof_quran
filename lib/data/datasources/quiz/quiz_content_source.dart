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
}

/// Reads the hosted content over HTTPS.
class HttpQuizContentSource implements QuizContentSource {
  final Dio _dio;
  final String _baseUrl;

  HttpQuizContentSource({required Dio dio, required String baseUrl})
    : _dio = dio,
      _baseUrl = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';

  @override
  Future<List<int>> read(String relativePath) async {
    final url = '$_baseUrl$relativePath';
    try {
      final response = await _dio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );
      final data = response.data;
      if (data == null) {
        throw QuizContentException('Empty response for $relativePath');
      }
      return data;
    } on DioException catch (e) {
      throw QuizContentException(
        'Could not download $relativePath',
        e.message ?? e.type,
      );
    }
  }
}

/// Reads a local copy of the content folder.
class FileQuizContentSource implements QuizContentSource {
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
