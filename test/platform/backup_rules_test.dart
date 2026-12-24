import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/services/backup_exclusions.dart';
import 'package:wolof_quran/data/datasources/database_helper.dart';

/// The files read by Android and iOS name things of the Dart code: nothing
/// else would tell that one of them changed.
void main() {
  const res = 'android/app/src/main/res/xml';
  final includes = RegExp(r'<include domain="(\w+)" path="([^"]+)" />');

  Set<String> includedIn(String file) => {
    for (final match in includes.allMatches(
      File('$res/$file').readAsStringSync(),
    ))
      '${match[1]}/${match[2]}',
  };

  test('Android backs up the database and the settings, nothing else', () {
    const wanted = {
      'database/${DatabaseHelper.fileName}',
      'database/${DatabaseHelper.fileName}-journal',
      'database/${DatabaseHelper.fileName}-wal',
      'sharedpref/FlutterSharedPreferences.xml',
    };
    expect(includedIn('data_extraction_rules.xml'), wanted);
    expect(includedIn('backup_rules.xml'), wanted);

    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android:allowBackup="true"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
  });

  test('iOS answers on the channel of the Dart side', () {
    final delegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    expect(delegate, contains('"${BackupExclusions.channel.name}"'));
    expect(delegate, contains('isExcludedFromBackup = true'));
  });
}
