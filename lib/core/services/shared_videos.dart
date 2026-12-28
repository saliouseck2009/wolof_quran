import 'dart:io';

import 'package:path/path.dart' as p;

/// Videos of verses that were shared: the app keeps no copy of them, as they
/// carry the recitation of Quran Foundation.
abstract final class SharedVideos {
  static final RegExp _name = RegExp(r'^chapter_\d+_verses?_[\d_]+\.mp4$');

  /// Where the sharing plugin puts its own copy on Android.
  static const String _pluginFolder = 'share_plus';

  /// The app that receives a video may still be reading it.
  static const Duration _patience = Duration(hours: 1);

  /// Deletes those left by an earlier use of the app. Never fails.
  static Future<void> clear(
    Directory temporary, {
    DateTime Function() now = DateTime.now,
  }) async {
    final limit = now().subtract(_patience);
    for (final folder in [
      temporary,
      Directory(p.join(temporary.path, _pluginFolder)),
    ]) {
      try {
        await for (final file in folder.list()) {
          if (file is! File || !_name.hasMatch(p.basename(file.path))) continue;
          if ((await file.lastModified()).isBefore(limit)) await file.delete();
        }
      } on FileSystemException {
        // No such folder, or a file that goes at the next launch.
      }
    }
  }
}
