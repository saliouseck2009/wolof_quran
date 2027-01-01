import '../../domain/entities/queued_audio_download_task.dart';
import '../services/audio_download_queue_service.dart';
import 'analytics.dart';

/// Counts the surah downloads, and why they fail.
class DownloadAnalytics {
  final AnalyticsService Function() _service;
  final Set<String> _running = {};

  DownloadAnalytics([AnalyticsService Function()? service])
    : _service = service ?? (() => analytics);

  static void follow(AudioDownloadQueueService queue) {
    final tracker = DownloadAnalytics();
    queue.tasks.listen(tracker.onTasks);
    queue.completedTasks.listen(tracker.onCompleted);
    queue.failedTasks.listen(tracker.onFailed);
  }

  void onTasks(List<QueuedAudioDownloadTask> tasks) {
    for (final task in tasks) {
      if (task.status != QueuedAudioDownloadStatus.downloading) continue;
      // The queue publishes at each step of the progress bar.
      if (!_running.add(_key(task))) continue;
      _log(AnalyticsEvents.downloadStart, task);
    }
  }

  void onCompleted(QueuedAudioDownloadTask task) {
    _running.remove(_key(task));
    _log(AnalyticsEvents.downloadSuccess, task, {'update': task.isUpdate});
  }

  void onFailed(QueuedAudioDownloadTask task) {
    _running.remove(_key(task));
    _log(AnalyticsEvents.downloadFail, task, {
      'reason': downloadFailureReason(task.error),
      'update': task.isUpdate,
    });
  }

  String _key(QueuedAudioDownloadTask task) =>
      '${task.reciterId}_${task.surahNumber}';

  void _log(
    String name,
    QueuedAudioDownloadTask task, [
    Map<String, Object?> more = const {},
  ]) => _service().logEvent(name, {
    ...surahParameters(task.surahNumber),
    'reciter': task.reciterId,
    ...more,
  });
}

/// A short code: the message itself may hold a path of the phone.
String downloadFailureReason(String? error) {
  final text = (error ?? '').toLowerCase();
  bool has(List<String> words) => words.any(text.contains);
  if (has(['no space', 'enospc', 'errno = 28'])) return 'storage_full';
  if (has(['timeout', 'timed out'])) return 'timeout';
  final status = RegExp(r'status code of (\d{3})').firstMatch(text);
  if (status != null) return 'http_${status.group(1)}';
  if (has(['connection', 'socket', 'network', 'host lookup', 'internet'])) {
    return 'network';
  }
  return 'other';
}
