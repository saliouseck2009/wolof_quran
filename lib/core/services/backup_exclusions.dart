import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Keeps out of the iCloud backup the folders the app can download or build
/// again: Apple asks for it, and they would fill the storage of the user.
///
/// Android has its own list (`res/xml/data_extraction_rules.xml`), which only
/// takes the database and the settings.
abstract final class BackupExclusions {
  @visibleForTesting
  static const channel = MethodChannel('com.saliouseck.wolofquran/backup');

  /// The mark stays on a folder but is lost when the folder is deleted, so
  /// this runs at every start. A missing folder is created to receive it.
  static Future<void> apply(
    Future<List<Directory>> Function() directories,
  ) async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      final paths = <String>[];
      for (final directory in await directories()) {
        await directory.create(recursive: true);
        paths.add(directory.path);
      }
      final excluded = await channel.invokeMethod<int>('exclude', paths);
      if (excluded != paths.length) {
        log('BackupExclusions: $excluded of ${paths.length} folders excluded');
      }
    } catch (e) {
      // Never in the way of the app: the next start tries again.
      log('BackupExclusions: not applied — $e');
    }
  }
}
