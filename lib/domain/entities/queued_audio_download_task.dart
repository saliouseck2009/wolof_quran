import 'package:equatable/equatable.dart';

import 'audio_mode.dart';

enum QueuedAudioDownloadStatus { queued, downloading, failed, completed }

extension QueuedAudioDownloadStatusX on QueuedAudioDownloadStatus {
  String get dbValue {
    switch (this) {
      case QueuedAudioDownloadStatus.queued:
        return 'queued';
      case QueuedAudioDownloadStatus.downloading:
        return 'downloading';
      case QueuedAudioDownloadStatus.failed:
        return 'failed';
      case QueuedAudioDownloadStatus.completed:
        return 'completed';
    }
  }

  static QueuedAudioDownloadStatus fromDb(String raw) {
    switch (raw) {
      case 'downloading':
        return QueuedAudioDownloadStatus.downloading;
      case 'failed':
        return QueuedAudioDownloadStatus.failed;
      case 'completed':
        return QueuedAudioDownloadStatus.completed;
      case 'queued':
      default:
        return QueuedAudioDownloadStatus.queued;
    }
  }
}

class QueuedAudioDownloadTask extends Equatable {
  final String reciterId;
  final int surahNumber;
  final QueuedAudioDownloadStatus status;
  final double progress;
  final int attemptCount;
  final String? error;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Known when the task ends: it replaced the files of a surah that was
  /// already on the phone. Not stored.
  final bool isUpdate;

  /// The other archive of the same surah has just been downloaded: this one is
  /// the second half of what the person asked for. Not stored.
  final bool isSecondHalf;

  const QueuedAudioDownloadTask({
    required this.reciterId,
    required this.surahNumber,
    required this.status,
    required this.progress,
    required this.attemptCount,
    required this.error,
    required this.createdAt,
    required this.updatedAt,
    this.isUpdate = false,
    this.isSecondHalf = false,
  });

  bool get isQueued => status == QueuedAudioDownloadStatus.queued;
  bool get isDownloading => status == QueuedAudioDownloadStatus.downloading;
  bool get isFailed => status == QueuedAudioDownloadStatus.failed;
  bool get isCompleted => status == QueuedAudioDownloadStatus.completed;

  String get key => '${reciterId}_$surahNumber';

  QueuedAudioDownloadTask copyWith({
    String? reciterId,
    int? surahNumber,
    QueuedAudioDownloadStatus? status,
    double? progress,
    int? attemptCount,
    String? error,
    bool clearError = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isUpdate,
    bool? isSecondHalf,
  }) {
    return QueuedAudioDownloadTask(
      reciterId: reciterId ?? this.reciterId,
      surahNumber: surahNumber ?? this.surahNumber,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      attemptCount: attemptCount ?? this.attemptCount,
      error: clearError ? null : (error ?? this.error),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isUpdate: isUpdate ?? this.isUpdate,
      isSecondHalf: isSecondHalf ?? this.isSecondHalf,
    );
  }

  @override
  List<Object?> get props => [
    reciterId,
    surahNumber,
    status,
    progress,
    attemptCount,
    error,
    createdAt,
    updatedAt,
    isUpdate,
    isSecondHalf,
  ];
}

/// What is left to download of a surah of [reciterId], as one download: with
/// the Wolof, it has two archives.
QueuedAudioDownloadTask? surahDownload(
  Iterable<QueuedAudioDownloadTask> tasks,
  String reciterId,
  int surahNumber, {
  required bool withWolof,
}) {
  QueuedAudioDownloadTask? of(String id) {
    for (final task in tasks) {
      if (task.reciterId == id && task.surahNumber == surahNumber) return task;
    }
    return null;
  }

  final own = of(reciterId);
  final wolof = withWolof ? of(wolofArchiveFor(reciterId)) : null;
  if (own == null || wolof == null) {
    final only = own ?? wolof;
    if (only == null) return null;
    return only.copyWith(
      reciterId: reciterId,
      progress: only.isSecondHalf ? 0.5 + only.progress / 2 : only.progress,
    );
  }
  // One failed: it is said once nothing is left to come.
  final status = [
    QueuedAudioDownloadStatus.downloading,
    QueuedAudioDownloadStatus.queued,
    QueuedAudioDownloadStatus.failed,
  ].firstWhere((status) => own.status == status || wolof.status == status);
  return own.copyWith(
    status: status,
    progress: (own.progress + wolof.progress) / 2,
    error: own.error ?? wolof.error,
  );
}
