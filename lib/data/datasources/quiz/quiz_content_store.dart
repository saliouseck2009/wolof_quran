import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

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
      final content = InstalledQuizContent(
        contentVersion: version,
        withdrawals: (json['withdrawals'] as List? ?? const [])
            .whereType<String>()
            .toSet(),
        packIds: packs.whereType<String>().toList(),
        installedAt: installedAt.toUtc(),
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
    });
    await writeAtomically(
      File(p.join(root.path, _pointerFile)),
      utf8.encode(json),
    );
  }

  /// The decoded JSON of an installed pack.
  Future<Map<String, dynamic>> readPack(String version, String packId) async {
    final file = await packFile(version, packId);
    return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
  }

  /// Deletes the folder of [version]; does nothing when it is missing.
  Future<void> deleteVersion(String version) async {
    final dir = Directory(p.join((await _rootDir()).path, version));
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  /// Deletes every version folder but [version] (older versions and
  /// leftovers of an interrupted install).
  Future<void> deleteVersionsExcept(String version) async {
    final root = await _rootDir();
    await for (final entity in root.list()) {
      if (entity is Directory && p.basename(entity.path) != version) {
        await entity.delete(recursive: true);
      }
    }
  }
}
