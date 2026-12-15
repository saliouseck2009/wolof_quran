import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wolof_quran/data/datasources/database_helper.dart';

/// A real sqlite database in a temporary folder, opened with the app's
/// schema and migrations.
class TestDatabase {
  final Directory dir;
  final Database db;

  TestDatabase._(this.dir, this.db);

  static Future<TestDatabase> open() async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('quiz_db');
    final db = await DatabaseHelper.openForTesting(
      databaseFactoryFfi,
      p.join(dir.path, 'test.db'),
    );
    return TestDatabase._(dir, db);
  }

  Future<void> dispose() async {
    await db.close();
    await dir.delete(recursive: true);
  }
}
