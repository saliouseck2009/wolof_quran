import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wolof_quran/core/services/backup_exclusions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory root;
  late List<MethodCall> calls;

  setUp(() {
    root = Directory.systemTemp.createTempSync('backup');
    calls = [];
    messenger.setMockMethodCallHandler(BackupExclusions.channel, (call) async {
      calls.add(call);
      return (call.arguments as List).length;
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(BackupExclusions.channel, null);
    root.deleteSync(recursive: true);
  });

  Future<List<Directory>> folders() async => [
    Directory(p.join(root.path, 'quran_audio')),
    Directory(p.join(root.path, 'support', 'quiz_audio')),
  ];

  test('iOS: the folders are created, then excluded', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await BackupExclusions.apply(folders);

    expect(calls.single.method, 'exclude');
    expect(calls.single.arguments, [
      p.join(root.path, 'quran_audio'),
      p.join(root.path, 'support', 'quiz_audio'),
    ]);
    for (final folder in await folders()) {
      expect(folder.existsSync(), isTrue);
    }
  });

  test('Android has its own list: nothing is asked', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await BackupExclusions.apply(folders);
    expect(calls, isEmpty);
  });

  test('a failure never reaches the app', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(BackupExclusions.channel, null);
    await BackupExclusions.apply(folders);
    await BackupExclusions.apply(() => throw const FileSystemException('no'));
  });
}
