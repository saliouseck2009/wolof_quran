import 'dart:ui';

import 'package:wolof_quran/core/services/backup_files.dart';
import 'package:wolof_quran/domain/entities/backup/progress_backup.dart';
import 'package:wolof_quran/domain/repositories/progress_backup_repository.dart';
import 'package:wolof_quran/presentation/widgets/backup/progress_backup_sheet.dart';
import 'package:wolof_quran/service_locator.dart';

/// A phone that never saved its progress: the pages show their reminder.
void registerFakeBackups() {
  if (locator.isRegistered<ProgressBackupServices>()) return;
  locator.registerSingleton<ProgressBackupServices>(
    ProgressBackupServices(
      repository: FakeProgressBackups(),
      files: FakeBackupFiles(),
      beforeRestore: () async {},
      afterRestore: () async {},
    ),
  );
}

class FakeProgressBackups implements ProgressBackupRepository {
  final List<String> calls = [];
  ProgressSummary phone = ProgressSummary(
    lastActivity: DateTime(2026, 12, 24, 8),
    goals: 1,
    bookmarks: 0,
    answers: 42,
  );
  Object? openError;
  Object? createError;
  Object? restoreError;

  @override
  DateTime? lastSavedAt;

  @override
  Future<String> create() async {
    if (createError case final error?) throw error;
    calls.add('create');
    return '/tmp/coran-wolof-2026-12-24.backup';
  }

  @override
  Future<OpenedBackup> open(String path) async {
    calls.add('open $path');
    if (openError case final error?) throw error;
    return OpenedBackup(
      path: '/tmp/backup.db',
      createdAt: DateTime(2026, 12, 20, 21),
      summary: ProgressSummary(
        lastActivity: DateTime(2026, 12, 20),
        goals: 3,
        bookmarks: 12,
        answers: 1204,
      ),
    );
  }

  @override
  Future<void> restore(OpenedBackup backup) async {
    calls.add('restore');
    if (restoreError case final error?) throw error;
  }

  @override
  Future<void> discard(OpenedBackup backup) async => calls.add('discard');

  @override
  Future<ProgressSummary> current() async => phone;

  @override
  Future<void> markSaved() async {
    calls.add('saved');
    lastSavedAt = DateTime(2026, 12, 24, 9);
  }
}

class FakeBackupFiles implements BackupFiles {
  bool shares = true;
  String? picked = '/picked/file';
  Rect? origin;
  int cleared = 0;

  @override
  Future<bool> share(String path, Rect origin) async {
    this.origin = origin;
    return shares;
  }

  @override
  Future<String?> pick() async => picked;

  @override
  Future<void> clear() async => cleared++;
}
