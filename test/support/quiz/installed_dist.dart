import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:wolof_quran/data/datasources/quiz/quiz_content_installer.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_source.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_store.dart';

/// The content of `docs/quiz/dist/` installed in a temporary folder, as
/// the app installs the hosted content.
class InstalledDist {
  final Directory root;
  final QuizContentStore store;

  InstalledDist._(this.root, this.store);

  /// The games of the first wave are open, and [enabledGames]: a test does
  /// not depend on the games the owner opens remotely, which may need a pack
  /// it does not install. [asPublished] keeps the published rules.
  static Future<InstalledDist> create({
    List<String> packIds = const ['regles', 'textes', 'recits'],
    Set<String> enabledGames = const {},
    bool asPublished = false,
  }) async {
    final root = await Directory.systemTemp.createTemp('quiz_dist');
    final store = QuizContentStore(
      () async => Directory(p.join(root.path, 'quiz')),
    );
    await QuizContentInstaller(
      source: FileQuizContentSource(Directory('docs/quiz/dist')),
      store: store,
      packIds: packIds,
    ).install();
    if (!asPublished && packIds.contains('regles')) {
      final content = (await store.readCurrent())!;
      final file = await store.packFile(content.contentVersion, 'regles');
      final rules = jsonDecode(await file.readAsString()) as Map;
      rules['vagues_actives'] = [1, 2, 3];
      for (final MapEntry(key: id, value: game as Map)
          in (rules['jeux'] as Map).entries) {
        if (enabledGames.contains(id)) {
          game['active'] = true;
        } else if ((game['vague'] ?? 0) as int > 1) {
          game['active'] = false;
        }
      }
      await file.writeAsString(jsonEncode(rules));
    }
    return InstalledDist._(root, store);
  }

  /// A store over an empty folder: nothing installed.
  static Future<InstalledDist> empty() async {
    final root = await Directory.systemTemp.createTemp('quiz_empty');
    return InstalledDist._(
      root,
      QuizContentStore(() async => Directory(p.join(root.path, 'quiz'))),
    );
  }

  Future<void> dispose() => root.delete(recursive: true);
}
