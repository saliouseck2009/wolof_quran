import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

/// The phone's side of the backup file: where it is sent, where it is
/// picked. Swapped for a fake in tests.
abstract class BackupFiles {
  /// Opens the share sheet from [origin]; true when a place was chosen.
  Future<bool> share(String path, Rect origin);

  /// Path of the file chosen by the person, null when they chose none.
  Future<String?> pick();

  /// Removes the copies the picker made.
  Future<void> clear();
}

class DeviceBackupFiles implements BackupFiles {
  const DeviceBackupFiles();

  @override
  Future<bool> share(String path, Rect origin) async {
    final result = await Share.shareXFiles(
      [XFile(path, mimeType: 'application/octet-stream')],
      subject: p.basename(path),
      sharePositionOrigin: origin,
    );
    return result.status == ShareResultStatus.success;
  }

  @override
  Future<String?> pick() async {
    // Any file: phones do not know this kind, its content is checked.
    final result = await FilePicker.pickFiles();
    return result?.files.single.path;
  }

  @override
  Future<void> clear() async {
    try {
      await FilePicker.clearTemporaryFiles();
    } catch (e) {
      debugPrint('BackupFiles: copies not removed — $e');
    }
  }
}
