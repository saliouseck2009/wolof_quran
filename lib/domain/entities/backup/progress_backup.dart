import 'package:equatable/equatable.dart';

/// What a progress holds, in figures: enough to tell two of them apart.
class ProgressSummary extends Equatable {
  /// Last answer, page read, verse learned or bookmark; null when there is
  /// nothing yet.
  final DateTime? lastActivity;
  final int goals;
  final int bookmarks;
  final int answers;

  const ProgressSummary({
    required this.lastActivity,
    required this.goals,
    required this.bookmarks,
    required this.answers,
  });

  bool get isEmpty => lastActivity == null;

  @override
  List<Object?> get props => [lastActivity, goals, bookmarks, answers];
}

/// A backup file that was read, checked and brought to the schema of this
/// version: it can replace the progress of the phone.
class OpenedBackup extends Equatable {
  /// The unpacked database, in a temporary folder.
  final String path;
  final DateTime createdAt;
  final ProgressSummary summary;

  const OpenedBackup({
    required this.path,
    required this.createdAt,
    required this.summary,
  });

  @override
  List<Object?> get props => [path, createdAt, summary];
}

enum BackupError {
  /// Another file, or a damaged one.
  unreadable,

  /// Made by a version of the app more recent than this one.
  newer,
}

class BackupException implements Exception {
  final BackupError error;

  /// What went wrong, for the logs.
  final Object? cause;

  const BackupException(this.error, [this.cause]);

  @override
  String toString() => 'BackupException(${error.name}, $cause)';
}
