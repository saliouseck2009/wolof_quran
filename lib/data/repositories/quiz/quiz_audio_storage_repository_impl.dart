import '../../../domain/entities/quiz/quiz_audio_storage.dart';
import '../../../domain/repositories/quiz/quiz_audio_storage_repository.dart';
import '../../datasources/quiz/quiz_audio_cache.dart';
import '../../datasources/quiz/quiz_audio_download_queue.dart';

/// Devine lots of the `audio` pack: `devine-<level>` and its verse refs.
class QuizAudioLotRefs {
  final String level;
  final List<String> refs;
  final int bytes;

  const QuizAudioLotRefs({
    required this.level,
    required this.refs,
    required this.bytes,
  });

  /// The `devine-…` entries of the pack's `lots`, in pack order.
  static List<QuizAudioLotRefs> devineLots(Map<String, dynamic> pack) => [
    for (final lot in (pack['lots'] as List).cast<Map<String, dynamic>>())
      if ('${lot['id']}'.startsWith('devine-'))
        QuizAudioLotRefs(
          level: '${lot['id']}'.substring('devine-'.length),
          refs: (lot['refs'] as List).cast<String>(),
          bytes: (lot['octets_mp3_32'] as num?)?.toInt() ?? 0,
        ),
  ];
}

class QuizAudioStorageRepositoryImpl implements QuizAudioStorageRepository {
  QuizAudioStorageRepositoryImpl({
    required this.cache,
    required this.queue,
    required this.lots,
    required this.expectedBytes,
    required this.reciterId,
    required this.bitrateKbps,
  });

  final QuizAudioCache cache;
  final QuizAudioDownloadQueue queue;
  final List<QuizAudioLotRefs> lots;
  final Map<String, int> expectedBytes;
  final String reciterId;
  final int bitrateKbps;

  @override
  Future<QuizAudioStorageState> state() async {
    final cached = await cache.entries(
      reciterId: reciterId,
      bitrateKbps: bitrateKbps,
    );
    final pending = await queue.pendingGroups();
    final wifi = await queue.hasWifi();
    return QuizAudioStorageState(
      usedBytes: await cache.usedBytes(),
      lots: [
        for (final lot in lots)
          () {
            final present = lot.refs.where(cached.containsKey);
            final total = lot.refs.fold<int>(
              0,
              (sum, ref) => sum + (expectedBytes[ref] ?? 0),
            );
            final waitsForWifi = pending[lot.level];
            return QuizAudioLot(
              level: lot.level,
              verseCount: lot.refs.length,
              cachedVerses: present.length,
              totalBytes: total > 0 ? total : lot.bytes,
              cachedBytes: present.fold(0, (sum, ref) => sum + cached[ref]!),
              pending: waitsForWifi != null,
              waitingWifi: waitsForWifi == true && !wifi,
            );
          }(),
      ],
    );
  }

  @override
  Future<void> setWifiOnly(bool wifiOnly) => queue.setWifiOnly(wifiOnly);

  @override
  Future<int> removeListenedVerses() => cache.removeExcept(
    {for (final lot in lots) ...lot.refs},
    reciterId: reciterId,
    bitrateKbps: bitrateKbps,
  );

  @override
  Future<void> clear() => cache.clear();
}
