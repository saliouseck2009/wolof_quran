import '../entities/backup/progress_backup.dart';

/// The backup file: everything the player did, in one small file they keep
/// where they want. Never the audio, which can be downloaded again.
abstract class ProgressBackupRepository {
  /// Writes the file in a temporary folder and returns its path.
  Future<String> create();

  /// Reads the file at [path] without changing anything on the phone.
  /// Throws a [BackupException] when it cannot be used.
  Future<OpenedBackup> open(String path);

  /// Replaces the progress of the phone by [backup], all of it or nothing.
  Future<void> restore(OpenedBackup backup);

  /// Forgets an opened file that is not restored.
  Future<void> discard(OpenedBackup backup);

  /// The progress of this phone.
  Future<ProgressSummary> current();

  /// When a file was last saved from this phone.
  DateTime? get lastSavedAt;

  Future<void> markSaved();
}
