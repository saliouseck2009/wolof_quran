import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wolof_quran/data/datasources/downloaded_files_check.dart';

import '../../support/quiz/test_database.dart';

void main() {
  late TestDatabase database;

  setUp(() async => database = await TestDatabase.open());
  tearDown(() => database.dispose());

  String folder(String reciter, int surah) =>
      p.join(database.dir.path, reciter, '$surah');

  Future<void> row(int surah, {bool complete = true}) =>
      database.db.insert('downloaded_surahs', {
        'reciter_id': 'imam',
        'surah_number': surah,
        'file_path': '/an/old/phone/$surah',
        'is_complete': complete ? 1 : 0,
        'downloaded_at': 0,
      });

  Future<List<int>> kept() async => [
    for (final row in await database.db.query(
      'downloaded_surahs',
      orderBy: 'surah_number',
    ))
      row['surah_number']! as int,
  ];

  DownloadedFilesCheck check([Future<String> Function(String, int)? pathOf]) =>
      DownloadedFilesCheck(
        () async => database.db,
        pathOf ?? (reciter, surah) async => folder(reciter, surah),
      );

  test('forgets only the surahs whose files are gone', () async {
    for (final surah in [1, 2, 3]) {
      await row(surah);
    }
    await row(4, complete: false);
    File(p.join(folder('imam', 1), '1.mp3')).createSync(recursive: true);
    Directory(folder('imam', 2)).createSync(recursive: true);

    expect(await check().run(), 2);
    // 4 was never complete: the download queue looks after it.
    expect(await kept(), [1, 4]);
    expect(await check().run(), 0);
  });

  test('a folder that cannot be read forgets nothing', () async {
    await row(1);
    await expectLater(
      check((_, _) => throw const FileSystemException('locked')).run(),
      throwsA(isA<FileSystemException>()),
    );
    expect(await kept(), [1]);
  });
}
