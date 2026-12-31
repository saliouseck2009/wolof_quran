import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

import '../../../core/reading/local_date.dart';
import '../../../domain/entities/quiz/installed_quiz_content.dart';

/// The installed quiz content on disk:
///
/// ```text
/// <root>/current.json                  pointer to the installed version
/// <root>/<content version>/<id>.json   decompressed, verified packs
/// ```
///
/// `current.json` is written last, so a version only becomes visible once
/// all its packs are in place.
class QuizContentStore {
  static const String _pointerFile = 'current.json';
  static const String _updateStateFile = 'update_state.json';

  final Future<Directory> Function() _root;

  /// [root] gives the folder of the content, created when missing.
  QuizContentStore(this._root);

  Future<Directory> _rootDir() async {
    final dir = await _root();
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// The installed version, or null when none is installed, the pointer is
  /// unreadable or one of its packs is missing.
  Future<InstalledQuizContent?> readCurrent() async {
    final root = await _rootDir();
    final pointer = File(p.join(root.path, _pointerFile));
    if (!await pointer.exists()) return null;
    try {
      final json = jsonDecode(await pointer.readAsString());
      if (json is! Map) return null;
      final version = json['content_version'];
      final packs = json['packs'];
      final installedAt = DateTime.tryParse('${json['installed_at']}');
      if (version is! String || packs is! List || installedAt == null) {
        return null;
      }
      final hashes = json['pack_sha256'];
      final content = InstalledQuizContent(
        contentVersion: version,
        withdrawals: (json['withdrawals'] as List? ?? const [])
            .whereType<String>()
            .toSet(),
        packIds: packs.whereType<String>().toList(),
        installedAt: installedAt.toUtc(),
        packHashes: hashes is Map
            ? {
                for (final entry in hashes.entries)
                  if (entry.value is String) '${entry.key}': entry.value,
              }
            : const {},
      );
      for (final id in content.packIds) {
        if (!await packFile(
          content.contentVersion,
          id,
        ).then((f) => f.exists())) {
          return null;
        }
      }
      return content;
    } on FormatException {
      return null;
    } on FileSystemException {
      return null;
    }
  }

  /// The folder of [version], created when missing.
  Future<Directory> versionDir(String version) async {
    final dir = Directory(p.join((await _rootDir()).path, version));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> packFile(String version, String packId) async =>
      File(p.join((await _rootDir()).path, version, '$packId.json'));

  /// Writes [bytes] to a temporary file, then renames it over [target], so
  /// [target] is never left half written.
  Future<void> writeAtomically(File target, List<int> bytes) async {
    final temp = File('${target.path}.tmp');
    await temp.writeAsBytes(bytes, flush: true);
    await temp.rename(target.path);
  }

  /// Makes [content] the installed version.
  Future<void> writeCurrent(InstalledQuizContent content) async {
    final root = await _rootDir();
    final json = jsonEncode({
      'content_version': content.contentVersion,
      'withdrawals': content.withdrawals.toList()..sort(),
      'packs': content.packIds,
      'installed_at': content.installedAt.toUtc().toIso8601String(),
      'pack_sha256': content.packHashes,
    });
    await writeAtomically(
      File(p.join(root.path, _pointerFile)),
      utf8.encode(json),
    );
  }

  /// What the last update check left: the manifest validator, the day of
  /// the check and the app version the content asked for.
  Future<QuizUpdateState> readUpdateState() async {
    final file = File(p.join((await _rootDir()).path, _updateStateFile));
    try {
      if (!await file.exists()) return const QuizUpdateState();
      final json = jsonDecode(await file.readAsString());
      if (json is! Map) return const QuizUpdateState();
      final checkedOn = json['checked_on'];
      return QuizUpdateState(
        etag: json['etag'] as String?,
        checkedOn: checkedOn is String ? LocalDate.tryParse(checkedOn) : null,
        appUpdateRequired: json['app_update_required'] as String?,
      );
    } on FormatException {
      return const QuizUpdateState();
    } on TypeError {
      return const QuizUpdateState();
    } on FileSystemException {
      return const QuizUpdateState();
    }
  }

  Future<void> writeUpdateState(QuizUpdateState state) async {
    final root = await _rootDir();
    await writeAtomically(
      File(p.join(root.path, _updateStateFile)),
      utf8.encode(
        jsonEncode({
          'etag': state.etag,
          'checked_on': state.checkedOn?.toString(),
          'app_update_required': state.appUpdateRequired,
        }),
      ),
    );
  }

  /// A pack under this size is read in less time than an isolate starts.
  static const int _smallPackBytes = 16 * 1024;

  /// The decoded JSON of an installed pack.
  Future<Map<String, dynamic>> readPack(String version, String packId) =>
      parsePack(version, packId, _asIs);

  static Map<String, dynamic> _asIs(Map<String, dynamic> json) => json;

  /// What [parse] makes of an installed pack. Away from the screens: some
  /// packs hold two megabytes, and the page that asks shows a spinner.
  ///
  /// [parse] runs in an isolate: it may only hold plain data.
  Future<T> parsePack<T>(
    String version,
    String packId,
    T Function(Map<String, dynamic> json) parse,
  ) async {
    final file = await packFile(version, packId);
    final path = file.path;
    return await file.length() < _smallPackBytes
        ? _parseFile(path, parse)
        : _parseAway(path, parse);
  }

  // Its own method: the closure sent must hold nothing else.
  static Future<T> _parseAway<T>(
    String path,
    T Function(Map<String, dynamic> json) parse,
  ) => Isolate.run(() => _parseFile(path, parse));

  static T _parseFile<T>(
    String path,
    T Function(Map<String, dynamic> json) parse,
  ) => parse(jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>);

  /// Deletes the folder of [version]; does nothing when it is missing.
  Future<void> deleteVersion(String version) async {
    final dir = Directory(p.join((await _rootDir()).path, version));
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  /// Deletes every version folder but [versions] (older versions and
  /// leftovers of an interrupted install).
  Future<void> deleteVersionsExcept(Set<String> versions) async {
    final root = await _rootDir();
    await for (final entity in root.list()) {
      if (entity is Directory && !versions.contains(p.basename(entity.path))) {
        await entity.delete(recursive: true);
      }
    }
  }
}

/// State of the daily content check, kept next to the content.
class QuizUpdateState {
  /// Validator of the last manifest read, sent as `If-None-Match`.
  final String? etag;

  /// Local day of the last successful check.
  final LocalDate? checkedOn;

  /// App version the hosted content needs, when newer than the app.
  final String? appUpdateRequired;

  const QuizUpdateState({this.etag, this.checkedOn, this.appUpdateRequired});
}
