import 'dart:developer';
import 'dart:io';

import 'package:sqflite/sqflite.dart';

/// The backup of the phone brings back the database, never the audio. After a
/// restoration, `downloaded_surahs` still says that surahs are on the phone:
/// this forgets those whose files are gone, so that the app offers to
/// download them again.
class DownloadedFilesCheck {
  final Future<Database> Function() _database;

  /// Folder of the audio files of a surah.
  final Future<String> Function(String reciterId, int surahNumber) _pathOf;

  DownloadedFilesCheck(this._database, this._pathOf);

  /// Returns how many surahs were forgotten.
  Future<int> run() async {
    final db = await _database();
    final rows = await db.query(
      'downloaded_surahs',
      columns: ['id', 'reciter_id', 'surah_number'],
      where: 'is_complete = 1',
    );
    var forgotten = 0;
    for (final row in rows) {
      final directory = Directory(
        await _pathOf(
          row['reciter_id']! as String,
          row['surah_number']! as int,
        ),
      );
      if (await _hasAudio(directory)) continue;
      await db.delete(
        'downloaded_surahs',
        where: 'id = ? AND is_complete = 1',
        whereArgs: [row['id']],
      );
      forgotten++;
    }
    if (forgotten > 0) {
      log('DownloadedFilesCheck: $forgotten surahs without their files');
    }
    return forgotten;
  }

  static Future<bool> _hasAudio(Directory directory) async {
    if (!await directory.exists()) return false;
    return directory.list().any((entry) => entry is File);
  }
}
