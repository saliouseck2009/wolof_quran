import 'dart:async';

import 'package:rxdart/rxdart.dart';

import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/queued_audio_download_task.dart';
import '../../domain/repositories/audio_repository.dart';
import '../../domain/repositories/download_queue_repository.dart';
import '../../domain/repositories/download_repository.dart';

enum EnqueueAudioDownloadResult {
  enqueued,
  alreadyQueued,
  alreadyDownloaded,
  alreadyInProgress,
}

class AudioDownloadQueueService {
  final DownloadQueueRepository _queueRepository;
  final AudioRepository _audioRepository;
  final DownloadRepository _downloadRepository;
  final Future<bool> Function() _hasWifi;

  /// What is downloaded with a surah of a reciter: his Wolof too, even when he
  /// is heard alone.
  final Future<List<String>> Function(String reciterId) archivesOf;

  /// Updates that may use mobile data: the person said so in this session.
  /// Every other update waits for Wi-Fi.
  final Set<String> _mobileDataAllowed = <String>{};

  final BehaviorSubject<List<QueuedAudioDownloadTask>> _tasksSubject =
      BehaviorSubject<List<QueuedAudioDownloadTask>>.seeded(const []);
  final PublishSubject<QueuedAudioDownloadTask> _completedSubject =
      PublishSubject<QueuedAudioDownloadTask>();
  final PublishSubject<QueuedAudioDownloadTask> _failedSubject =
      PublishSubject<QueuedAudioDownloadTask>();

  /// The Wolof of a surah is asked for by itself, not for a reciter.
  final Future<void> Function(int surahNumber)? onWolofAlone;

  /// See [QueuedAudioDownloadTask.isSecondHalf].
  final Set<String> _secondHalves = <String>{};

  final Map<String, double> _lastPersistedProgress = <String, double>{};
  final Map<String, DateTime> _lastPersistedAt = <String, DateTime>{};

  bool _initialized = false;
  bool _isProcessing = false;

  static const int _maxAutoAttempts = 2;

  AudioDownloadQueueService({
    required DownloadQueueRepository queueRepository,
    required AudioRepository audioRepository,
    required DownloadRepository downloadRepository,
    Future<bool> Function()? hasWifi,
    Future<List<String>> Function(String reciterId)? archivesOf,
    this.onWolofAlone,
  }) : _queueRepository = queueRepository,
       _audioRepository = audioRepository,
       _downloadRepository = downloadRepository,
       _hasWifi = hasWifi ?? (() async => true),
       archivesOf = archivesOf ?? ((reciterId) async => [reciterId]);

  Stream<List<QueuedAudioDownloadTask>> get tasks => _tasksSubject.stream;
  Stream<QueuedAudioDownloadTask> get completedTasks =>
      _completedSubject.stream;
  Stream<QueuedAudioDownloadTask> get failedTasks => _failedSubject.stream;

  List<QueuedAudioDownloadTask> get currentTasks => _tasksSubject.value;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;
    await _queueRepository.requeueInterruptedDownloads();
    await _publishTasks();
    unawaited(_processQueue());
  }

  /// Queues what is missing of a surah. With the Wolof, its two archives are
  /// written together: closing the app right after loses neither. Changing the
  /// mode later does not change what was asked for.
  ///
  /// [archives] replaces [archivesOf].
  Future<EnqueueAudioDownloadResult> enqueue(
    String reciterId,
    int surahNumber, {
    List<String>? archives,
  }) async => (await enqueueMany(reciterId, [
    surahNumber,
  ], archives: archives))[surahNumber]!;

  Future<Map<int, EnqueueAudioDownloadResult>> enqueueMany(
    String reciterId,
    List<int> surahNumbers, {
    List<String>? archives,
  }) async {
    archives ??= await archivesOf(reciterId);
    if (reciterId == wolofArchiveId) {
      for (final surahNumber in surahNumbers) {
        await onWolofAlone?.call(surahNumber);
      }
    }
    final results = <int, EnqueueAudioDownloadResult>{};
    final missing = <({String reciterId, int surahNumber})>[];
    for (final surahNumber in surahNumbers) {
      var result = EnqueueAudioDownloadResult.alreadyDownloaded;
      for (final id in archives) {
        switch (await _stateOf(id, surahNumber)) {
          case EnqueueAudioDownloadResult.enqueued:
            missing.add((reciterId: id, surahNumber: surahNumber));
            result = EnqueueAudioDownloadResult.enqueued;
          case EnqueueAudioDownloadResult.alreadyDownloaded:
            break;
          case final waiting:
            if (result != EnqueueAudioDownloadResult.enqueued) result = waiting;
        }
      }
      results[surahNumber] = result;
    }
    if (missing.isNotEmpty) {
      await _queueRepository.enqueueTogether(missing);
      await _publishTasks();
      unawaited(_processQueue());
    }
    return results;
  }

  /// [EnqueueAudioDownloadResult.enqueued] when the archive is to be queued.
  Future<EnqueueAudioDownloadResult> _stateOf(
    String archiveId,
    int surahNumber,
  ) async {
    if (_downloadRepository.isSurahDownloadInProgress(archiveId, surahNumber)) {
      return EnqueueAudioDownloadResult.alreadyInProgress;
    }
    if (await _downloadRepository.isSurahDownloaded(archiveId, surahNumber)) {
      return EnqueueAudioDownloadResult.alreadyDownloaded;
    }
    final task = await _queueRepository.getTask(archiveId, surahNumber);
    return task != null && (task.isQueued || task.isDownloading)
        ? EnqueueAudioDownloadResult.alreadyQueued
        : EnqueueAudioDownloadResult.enqueued;
  }

  /// Downloads again surahs that are already on the phone, to replace their
  /// files. The former files stay readable meanwhile, and after a failure.
  ///
  /// Without [mobileDataAllowed], a surah whose turn comes without Wi-Fi
  /// leaves the queue instead of using mobile data.
  Future<void> enqueueUpdates(
    String reciterId,
    Iterable<int> surahNumbers, {
    required bool mobileDataAllowed,
  }) async {
    for (final surahNumber in surahNumbers) {
      if (_downloadRepository.isSurahDownloadInProgress(
        reciterId,
        surahNumber,
      )) {
        continue;
      }
      final key = _keyOf(reciterId, surahNumber);
      if (mobileDataAllowed) {
        _mobileDataAllowed.add(key);
      } else {
        _mobileDataAllowed.remove(key);
      }
      await _addToQueue(reciterId, surahNumber);
    }
  }

  Future<EnqueueAudioDownloadResult> _addToQueue(
    String reciterId,
    int surahNumber,
  ) async {
    final existingTask = await _queueRepository.getTask(reciterId, surahNumber);
    if (existingTask != null &&
        (existingTask.isQueued || existingTask.isDownloading)) {
      return EnqueueAudioDownloadResult.alreadyQueued;
    }

    await _queueRepository.enqueue(reciterId, surahNumber);
    await _publishTasks();
    unawaited(_processQueue());
    return EnqueueAudioDownloadResult.enqueued;
  }

  /// Tries again what failed of a surah, with its Wolof if it needs it.
  Future<bool> retryFailed(String reciterId, int surahNumber) async {
    var retried = false;
    for (final id in await archivesOf(reciterId)) {
      final task = await _queueRepository.getTask(id, surahNumber);
      if (task == null || !task.isFailed) continue;
      await _queueRepository.markAsQueued(
        id,
        surahNumber,
        progress: 0,
        attemptCount: 0,
        clearError: true,
      );
      retried = true;
    }
    if (!retried) return false;
    // The Wolof may have failed for another reciter: his recitation is not
    // even queued.
    await enqueue(reciterId, surahNumber);
    await _publishTasks();
    unawaited(_processQueue());
    return true;
  }

  Future<void> clearFailed({String? reciterId}) async {
    await _queueRepository.clearFailed(reciterId: reciterId);
    await _publishTasks();
  }

  Future<bool> hasActiveOrQueuedForReciter(String reciterId) async {
    final tasks = await _queueRepository.getTasksForReciter(reciterId);
    return tasks.any((task) => task.isQueued || task.isDownloading);
  }

  Future<void> _processQueue() async {
    if (_isProcessing) {
      return;
    }
    _isProcessing = true;
    try {
      while (true) {
        final task = await _queueRepository.getNextQueuedTask();
        if (task == null) {
          break;
        }
        await _runTask(task);
      }
    } finally {
      _isProcessing = false;
    }

    final hasMore = await _queueRepository.getNextQueuedTask();
    if (hasMore != null && !_isProcessing) {
      unawaited(_processQueue());
    }
  }

  Future<void> _runTask(QueuedAudioDownloadTask task) async {
    final hasDownloadLock = _downloadRepository.tryStartSurahDownload(
      task.reciterId,
      task.surahNumber,
    );
    if (!hasDownloadLock) {
      _lastPersistedProgress.remove(task.key);
      _lastPersistedAt.remove(task.key);
      await _queueRepository.removeTask(task.reciterId, task.surahNumber);
      await _publishTasks();
      return;
    }

    try {
      // Only an update is queued for a surah that is on the phone.
      final isUpdate = await _downloadRepository.isSurahDownloaded(
        task.reciterId,
        task.surahNumber,
      );
      if (isUpdate &&
          !_mobileDataAllowed.contains(task.key) &&
          !await _hasWifi()) {
        await _queueRepository.removeTask(task.reciterId, task.surahNumber);
        await _publishTasks();
        return;
      }

      await _queueRepository.markAsDownloading(
        task.reciterId,
        task.surahNumber,
        progress: 0,
      );
      await _publishTasks();

      if (!isUpdate) {
        try {
          await _downloadRepository.markSurahAsInProgress(
            task.reciterId,
            task.surahNumber,
            '',
          );
        } catch (_) {
          // Download queue should continue even if DB progress metadata fails.
        }
      }

      final nextAttemptCount = task.attemptCount + 1;

      try {
        await _audioRepository.downloadSurahAudio(
          task.reciterId,
          task.surahNumber,
          onProgress: (progress) {
            _onProgress(task.reciterId, task.surahNumber, progress);
          },
        );

        final status = await _audioRepository.getSurahAudioStatus(
          task.reciterId,
          task.surahNumber,
        );
        final resolvedPath =
            (status.localPath != null && status.localPath!.isNotEmpty)
            ? status.localPath!
            : await _audioRepository.getSurahAudioPath(
                task.reciterId,
                task.surahNumber,
              );

        await _downloadRepository.markSurahAsDownloaded(
          task.reciterId,
          task.surahNumber,
          resolvedPath,
        );

        await _queueRepository.removeTask(task.reciterId, task.surahNumber);
        _lastPersistedProgress.remove(task.key);
        _lastPersistedAt.remove(task.key);
        _mobileDataAllowed.remove(task.key);
        await _noteSecondHalf(task);
        _completedSubject.add(
          task.copyWith(
            status: QueuedAudioDownloadStatus.completed,
            progress: 1.0,
            attemptCount: nextAttemptCount,
            updatedAt: DateTime.now(),
            isUpdate: isUpdate,
          ),
        );
        await _publishTasks();
      } catch (error) {
        // After a failed update, the former files are still there.
        if (!isUpdate) {
          try {
            await _downloadRepository.removeSurahDownload(
              task.reciterId,
              task.surahNumber,
            );
          } catch (_) {
            // Keep queue resilient even if cleanup fails.
          }
        }

        final errorMessage = _normalizeError(error);
        if (nextAttemptCount < _maxAutoAttempts) {
          await _queueRepository.markAsQueued(
            task.reciterId,
            task.surahNumber,
            progress: 0,
            attemptCount: nextAttemptCount,
            error: errorMessage,
            clearError: false,
          );
        } else {
          await _queueRepository.markAsFailed(
            task.reciterId,
            task.surahNumber,
            attemptCount: nextAttemptCount,
            error: errorMessage,
          );
          _mobileDataAllowed.remove(task.key);
          _failedSubject.add(
            task.copyWith(
              status: QueuedAudioDownloadStatus.failed,
              progress: 0,
              attemptCount: nextAttemptCount,
              error: errorMessage,
              updatedAt: DateTime.now(),
              isUpdate: isUpdate,
            ),
          );
        }
        await _publishTasks();
      }
    } finally {
      _downloadRepository.finishSurahDownload(task.reciterId, task.surahNumber);
    }
  }

  void _onProgress(String reciterId, int surahNumber, double progress) {
    final normalized = progress.clamp(0.0, 1.0);
    final key = _keyOf(reciterId, surahNumber);
    final now = DateTime.now();
    final lastProgress = _lastPersistedProgress[key] ?? -1;
    final lastTime = _lastPersistedAt[key];
    final shouldPersist =
        normalized >= 1.0 ||
        (normalized - lastProgress).abs() >= 0.02 ||
        (lastTime == null ||
            now.difference(lastTime) >= const Duration(milliseconds: 350));

    if (!shouldPersist) {
      return;
    }

    _lastPersistedProgress[key] = normalized;
    _lastPersistedAt[key] = now;

    unawaited(
      _queueRepository
          .updateProgress(reciterId, surahNumber, normalized)
          .then((_) => _publishTasks()),
    );
  }

  String _keyOf(String reciterId, int surahNumber) =>
      '${reciterId}_$surahNumber';

  /// After the recitation comes the Wolof of the same surah, in one progress.
  Future<void> _noteSecondHalf(QueuedAudioDownloadTask done) async {
    _secondHalves.remove(done.key);
    if (isWolofArchive(done.reciterId) || done.reciterId == imamSarrId) {
      return;
    }
    final wolof = await _queueRepository.getTask(
      wolofArchiveFor(done.reciterId),
      done.surahNumber,
    );
    if (wolof != null && wolof.isQueued) _secondHalves.add(wolof.key);
  }

  Future<void> _publishTasks() async {
    final tasks = await _queueRepository.getAllTasks();
    _tasksSubject.add([
      for (final task in tasks)
        _secondHalves.contains(task.key)
            ? task.copyWith(isSecondHalf: true)
            : task,
    ]);
  }

  String? _normalizeError(Object error) {
    final raw = '$error'.trim();
    if (raw.isEmpty) {
      return null;
    }
    if (raw.length <= 280) {
      return raw;
    }
    return raw.substring(0, 280);
  }

  Future<void> dispose() async {
    await _tasksSubject.close();
    await _completedSubject.close();
    await _failedSubject.close();
  }
}
