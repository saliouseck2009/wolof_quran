import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../../domain/entities/quiz/installed_quiz_content.dart';
import '../../../domain/entities/quiz/quiz_manifest.dart';
import '../../models/quiz/quiz_manifest_model.dart';
import 'quiz_content_exception.dart';
import 'quiz_content_source.dart';
import 'quiz_content_store.dart';

/// Installs the packs named by the hosted manifest: download, decompress,
/// check the SHA-256 of the JSON, write, then switch the `current.json`
/// pointer. Any failure leaves the previous version installed.
class QuizContentInstaller {
  final QuizContentSource _source;
  final QuizContentStore _store;
  final List<String> _packIds;
  final DateTime Function() _now;

  QuizContentInstaller({
    required QuizContentSource source,
    required QuizContentStore store,
    required List<String> packIds,
    DateTime Function()? now,
  }) : _source = source,
       _store = store,
       _packIds = List.unmodifiable(packIds),
       _now = now ?? DateTime.now;

  /// Installs the hosted version unless it is already installed, and
  /// returns the installed content with whether it is new. Throws
  /// [QuizContentException]; the previous version then stays.
  Future<(InstalledQuizContent, bool)> install() async {
    final manifest = await _readManifest();
    final current = await _store.readCurrent();
    if (current != null &&
        current.contentVersion == manifest.contentVersion &&
        _packIds.every(current.packIds.contains)) {
      return (current, false);
    }

    final version = manifest.contentVersion;
    final dir = await _store.versionDir(version);
    try {
      for (final id in _packIds) {
        final pack = manifest.pack(id);
        if (pack == null) {
          throw QuizContentException(
            'Pack "$id" missing from manifest $version',
          );
        }
        final json = await _downloadPack(pack);
        await _store.writeAtomically(await _store.packFile(version, id), json);
      }
      final content = InstalledQuizContent(
        contentVersion: version,
        withdrawals: manifest.withdrawals,
        packIds: _packIds,
        installedAt: _now().toUtc(),
      );
      await _store.writeCurrent(content);
      await _cleanUp(version);
      return (content, true);
    } catch (_) {
      // The current version may share this folder when only new packs were
      // missing: keep it then.
      if (current?.contentVersion != version) {
        await dir.delete(recursive: true).catchError((_) => dir);
      }
      rethrow;
    }
  }

  Future<QuizManifest> _readManifest() async {
    final bytes = _decompressIfGzip(await _source.read('manifest.json'));
    final QuizManifest manifest;
    try {
      manifest = QuizManifestModel.fromJson(
        jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
      );
    } on FormatException catch (e) {
      throw QuizContentException('Invalid manifest', e.message);
    } on TypeError catch (e) {
      throw QuizContentException('Invalid manifest', e);
    }
    if (manifest.schema != QuizManifest.supportedSchema) {
      throw QuizContentException(
        'Unsupported manifest schema ${manifest.schema}',
      );
    }
    return manifest;
  }

  Future<List<int>> _downloadPack(QuizPackInfo pack) async {
    final List<int> json;
    try {
      json = _decompressIfGzip(await _source.read(pack.file));
    } on FormatException catch (e) {
      throw QuizContentException('Corrupted archive ${pack.file}', e.message);
    }
    final digest = sha256.convert(json).toString();
    if (digest != pack.sha256Json) {
      throw QuizContentException(
        'SHA-256 mismatch for ${pack.file}: expected ${pack.sha256Json}, got $digest',
      );
    }
    return json;
  }

  /// The host may already have decompressed the `.gz` (a
  /// `Content-Encoding: gzip` header that the HTTP client honours): only
  /// gunzip bytes that start with the gzip magic number.
  static List<int> _decompressIfGzip(List<int> bytes) {
    if (bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b) {
      return gzip.decode(bytes);
    }
    return bytes;
  }

  Future<void> _cleanUp(String version) async {
    try {
      await _store.deleteVersionsExcept(version);
    } on FileSystemException catch (e) {
      // Old folders only waste space; the new version is installed.
      log('QuizContentInstaller: clean-up failed — $e');
    }
  }
}
