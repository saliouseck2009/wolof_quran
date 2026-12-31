import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../../core/quiz/app_version.dart';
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
  final Future<String> Function()? _appVersion;

  /// [appVersion] gives the installed app version, checked against the
  /// manifest's `app_version_min`; without it the check is skipped.
  QuizContentInstaller({
    required QuizContentSource source,
    required QuizContentStore store,
    required List<String> packIds,
    DateTime Function()? now,
    Future<String> Function()? appVersion,
  }) : _source = source,
       _store = store,
       _packIds = List.unmodifiable(packIds),
       _now = now ?? DateTime.now,
       _appVersion = appVersion;

  /// Installs the hosted version unless it is already installed, and
  /// returns the installed content with whether it is new. Throws
  /// [QuizContentException]; the previous version then stays.
  Future<(InstalledQuizContent, bool)> install() async {
    final result = await installIfChanged();
    return (result.content, result.installedNewVersion);
  }

  /// Like [install], but sends [etag] with the manifest read when the
  /// installed version has every required pack: an unchanged manifest is
  /// then not downloaded again. Packs whose SHA-256 did not change are
  /// copied from the installed version instead of downloaded.
  ///
  /// Throws [QuizAppUpdateRequired] when the content needs a newer app,
  /// and [QuizContentException] on any other failure; the installed
  /// version stays in both cases.
  ///
  /// [onProgress] gets the compressed bytes downloaded so far and the
  /// total to download, once the manifest is read and after each pack.
  Future<QuizInstallResult> installIfChanged({
    String? etag,
    QuizInstallProgress? onProgress,
  }) async {
    final current = await _store.readCurrent();
    final complete =
        current != null && _packIds.every(current.packIds.contains);
    final response = await _source.readIfChanged(
      'manifest.json',
      etag: complete ? etag : null,
    );
    if (response.notModified && complete) {
      await _cleanUp({current.contentVersion});
      return QuizInstallResult(
        content: current,
        installedNewVersion: false,
        etag: response.etag,
      );
    }
    final manifest = _parseManifest(response.bytes!);
    await _checkAppVersion(manifest);
    if (complete && current.contentVersion == manifest.contentVersion) {
      await _cleanUp({current.contentVersion});
      return QuizInstallResult(
        content: current,
        installedNewVersion: false,
        etag: response.etag,
      );
    }

    final version = manifest.contentVersion;
    final dir = await _store.versionDir(version);
    try {
      final packs = [
        for (final id in _packIds)
          manifest.pack(id) ??
              (throw QuizContentException(
                'Pack "$id" missing from manifest $version',
              )),
      ];
      final total = packs.fold(0, (sum, pack) => sum + pack.gzBytes);
      var done = 0;
      onProgress?.call(done, total);
      for (final pack in packs) {
        final target = await _store.packFile(version, pack.id);
        if (!await _reuseInstalledPack(current, pack.id, pack, target)) {
          await _store.writeAtomically(target, await _downloadPack(pack));
        }
        done += pack.gzBytes;
        onProgress?.call(done, total);
      }
      final content = InstalledQuizContent(
        contentVersion: version,
        withdrawals: manifest.withdrawals,
        packIds: _packIds,
        installedAt: _now().toUtc(),
        packHashes: {
          for (final id in _packIds) id: manifest.pack(id)!.sha256Json,
        },
      );
      await _store.writeCurrent(content);
      // A page may be reading the version just replaced: it stays until a
      // later check finds nothing new.
      await _cleanUp({version, if (current != null) current.contentVersion});
      return QuizInstallResult(
        content: content,
        installedNewVersion: true,
        etag: response.etag,
      );
    } catch (_) {
      // The current version may share this folder when only new packs were
      // missing: keep it then.
      if (current?.contentVersion != version) {
        await dir.delete(recursive: true).catchError((_) => dir);
      }
      rethrow;
    }
  }

  /// Copies the pack [id] of the installed version to [target] when its
  /// SHA-256 is the one the manifest expects. Returns false when the pack
  /// must be downloaded.
  Future<bool> _reuseInstalledPack(
    InstalledQuizContent? current,
    String id,
    QuizPackInfo pack,
    File target,
  ) async {
    if (current == null || current.packHashes[id] != pack.sha256Json) {
      return false;
    }
    final source = await _store.packFile(current.contentVersion, id);
    if (source.path == target.path) return true;
    try {
      final bytes = await source.readAsBytes();
      // Checked again: the installed file could have been damaged.
      if (sha256.convert(bytes).toString() != pack.sha256Json) return false;
      await _store.writeAtomically(target, bytes);
      return true;
    } on FileSystemException {
      return false;
    }
  }

  Future<void> _checkAppVersion(QuizManifest manifest) async {
    final appVersion = await _appVersion?.call();
    // Unknown version (`--` when the platform cannot tell): never block.
    if (appVersion == null || !RegExp(r'^\d').hasMatch(appVersion)) return;
    if (compareAppVersions(manifest.appVersionMin, appVersion) > 0) {
      throw QuizAppUpdateRequired(
        minVersion: manifest.appVersionMin,
        appVersion: appVersion,
      );
    }
  }

  QuizManifest _parseManifest(List<int> raw) {
    final bytes = _decompressIfGzip(raw);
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

  Future<void> _cleanUp(Set<String> kept) async {
    try {
      await _store.deleteVersionsExcept(kept);
    } on FileSystemException catch (e) {
      // Old folders only waste space; the new version is installed.
      log('QuizContentInstaller: clean-up failed — $e');
    }
  }
}

/// Progress of an install: compressed bytes done and to do.
typedef QuizInstallProgress = void Function(int doneBytes, int totalBytes);

/// What [QuizContentInstaller.installIfChanged] did.
class QuizInstallResult {
  final InstalledQuizContent content;
  final bool installedNewVersion;

  /// Validator of the manifest read, for the next check.
  final String? etag;

  const QuizInstallResult({
    required this.content,
    required this.installedNewVersion,
    this.etag,
  });
}
