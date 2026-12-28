import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/services/audio_download_queue_service.dart';
import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/queued_audio_download_task.dart';

class AudioDownloadQueueState extends Equatable {
  final List<QueuedAudioDownloadTask> tasks;
  final QueuedAudioDownloadTask? lastCompletedTask;
  final QueuedAudioDownloadTask? lastFailedTask;
  final int completionVersion;
  final int failureVersion;

  const AudioDownloadQueueState({
    this.tasks = const [],
    this.lastCompletedTask,
    this.lastFailedTask,
    this.completionVersion = 0,
    this.failureVersion = 0,
  });

  /// The download of a surah, in one piece even with its Wolof.
  QueuedAudioDownloadTask? taskFor(
    String reciterId,
    int surahNumber, {
    bool withWolof = false,
  }) => surahDownload(tasks, reciterId, surahNumber, withWolof: withWolof);

  /// How many surahs come before this one, itself included.
  int queuedPositionFor(
    String reciterId,
    int surahNumber, {
    bool withWolof = false,
  }) {
    final queue =
        tasks
            .where((task) => task.status == QueuedAudioDownloadStatus.queued)
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final surahs = <int>[];
    for (final task in queue) {
      final isAsked =
          task.surahNumber == surahNumber &&
          (task.reciterId == reciterId ||
              (withWolof && task.reciterId == wolofArchiveFor(reciterId)));
      if (isAsked) return surahs.length + 1;
      // The Wolof of a surah comes right after its recitation.
      if (isWolofArchive(task.reciterId) &&
          surahs.lastOrNull == task.surahNumber) {
        continue;
      }
      surahs.add(task.surahNumber);
    }
    return -1;
  }

  int taskCountForReciter(String reciterId, {bool withWolof = false}) => tasks
      .where(
        (task) =>
            task.reciterId == reciterId ||
            (withWolof && task.reciterId == wolofArchiveFor(reciterId)),
      )
      .length;

  bool hasActiveOrQueuedForReciter(String reciterId) {
    return tasks.any(
      (task) =>
          task.reciterId == reciterId &&
          (task.status == QueuedAudioDownloadStatus.queued ||
              task.status == QueuedAudioDownloadStatus.downloading),
    );
  }

  /// The surah whose download has just ended, with its Wolof if it needs it.
  QueuedAudioDownloadTask? completedSurahOf(
    String reciterId, {
    bool withWolof = false,
  }) {
    final done = lastCompletedTask;
    if (done == null ||
        done.reciterId != reciterId &&
            !(withWolof && done.reciterId == wolofArchiveFor(reciterId))) {
      return null;
    }
    final isWhole = !tasks.any(
      (task) =>
          task.key != done.key &&
          task.surahNumber == done.surahNumber &&
          (task.reciterId == reciterId ||
              withWolof && task.reciterId == wolofArchiveFor(reciterId)),
    );
    return isWhole ? done : null;
  }

  QueuedAudioDownloadTask? failedSurahOf(
    String reciterId, {
    bool withWolof = false,
  }) {
    final failed = lastFailedTask;
    return failed != null &&
            (failed.reciterId == reciterId ||
                withWolof && failed.reciterId == wolofArchiveFor(reciterId))
        ? failed
        : null;
  }

  AudioDownloadQueueState copyWith({
    List<QueuedAudioDownloadTask>? tasks,
    QueuedAudioDownloadTask? lastCompletedTask,
    bool clearLastCompletedTask = false,
    QueuedAudioDownloadTask? lastFailedTask,
    bool clearLastFailedTask = false,
    int? completionVersion,
    int? failureVersion,
  }) {
    return AudioDownloadQueueState(
      tasks: tasks ?? this.tasks,
      lastCompletedTask: clearLastCompletedTask
          ? null
          : (lastCompletedTask ?? this.lastCompletedTask),
      lastFailedTask: clearLastFailedTask
          ? null
          : (lastFailedTask ?? this.lastFailedTask),
      completionVersion: completionVersion ?? this.completionVersion,
      failureVersion: failureVersion ?? this.failureVersion,
    );
  }

  @override
  List<Object?> get props => [
    tasks,
    lastCompletedTask,
    lastFailedTask,
    completionVersion,
    failureVersion,
  ];
}

class AudioDownloadQueueCubit extends Cubit<AudioDownloadQueueState> {
  final AudioDownloadQueueService _queueService;

  StreamSubscription<List<QueuedAudioDownloadTask>>? _tasksSubscription;
  StreamSubscription<QueuedAudioDownloadTask>? _completedSubscription;
  StreamSubscription<QueuedAudioDownloadTask>? _failedSubscription;

  AudioDownloadQueueCubit({required AudioDownloadQueueService queueService})
    : _queueService = queueService,
      super(const AudioDownloadQueueState()) {
    _listen();
    unawaited(_queueService.initialize());
  }

  void _listen() {
    _tasksSubscription = _queueService.tasks.listen((tasks) {
      emit(state.copyWith(tasks: tasks));
    });

    _completedSubscription = _queueService.completedTasks.listen((task) {
      emit(
        state.copyWith(
          lastCompletedTask: task,
          completionVersion: state.completionVersion + 1,
        ),
      );
    });

    _failedSubscription = _queueService.failedTasks.listen((task) {
      emit(
        state.copyWith(
          lastFailedTask: task,
          failureVersion: state.failureVersion + 1,
        ),
      );
    });
  }

  Future<EnqueueAudioDownloadResult> enqueue(
    String reciterId,
    int surahNumber,
  ) {
    return _queueService.enqueue(reciterId, surahNumber);
  }

  Future<Map<int, EnqueueAudioDownloadResult>> enqueueMany(
    String reciterId,
    List<int> surahNumbers,
  ) {
    return _queueService.enqueueMany(reciterId, surahNumbers);
  }

  /// See [AudioDownloadQueueService.enqueueUpdates].
  Future<void> enqueueUpdates(
    String reciterId,
    Iterable<int> surahNumbers, {
    required bool mobileDataAllowed,
  }) {
    return _queueService.enqueueUpdates(
      reciterId,
      surahNumbers,
      mobileDataAllowed: mobileDataAllowed,
    );
  }

  Future<bool> retryFailed(String reciterId, int surahNumber) {
    return _queueService.retryFailed(reciterId, surahNumber);
  }

  Future<void> clearFailed({String? reciterId}) {
    return _queueService.clearFailed(reciterId: reciterId);
  }

  @override
  Future<void> close() async {
    await _tasksSubscription?.cancel();
    await _completedSubscription?.cancel();
    await _failedSubscription?.cancel();
    return super.close();
  }
}
