import '../../../domain/entities/quiz/quiz_audio_storage.dart';
import '../../../domain/repositories/quiz/quiz_audio_storage_repository.dart';
import '../../../domain/repositories/quiz/quiz_settings_repository.dart';
import '../../datasources/quiz/quiz_audio_cache.dart';
import '../../datasources/quiz/quiz_audio_download_queue.dart';

/// Lots of the `audio` pack: `devine-<level>` or `juz-<NN>`, and their
/// verse refs.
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
  static List<QuizAudioLotRefs> devineLots(Map<String, dynamic> pack) =>
      _lots(pack, 'devine-', (id) => id.substring('devine-'.length));

  /// The 30 `juz-…` entries, in the order of the Quran.
  static List<QuizAudioLotRefs> juzLots(Map<String, dynamic> pack) =>
      _lots(pack, 'juz-', (id) => id)
        ..sort((a, b) => a.level.compareTo(b.level));

  static List<QuizAudioLotRefs> _lots(
    Map<String, dynamic> pack,
    String prefix,
    String Function(String id) level,
  ) => [
    for (final lot in (pack['lots'] as List).cast<Map<String, dynamic>>())
      if ('${lot['id']}'.startsWith(prefix))
        QuizAudioLotRefs(
          level: level('${lot['id']}'),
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
    this.juz = const [],
    this.settings,
  });

  final QuizAudioCache cache;
  final QuizAudioDownloadQueue queue;
  final List<QuizAudioLotRefs> lots;
  final List<QuizAudioLotRefs> juz;

  /// Remembers the juz downloaded on purpose.
  final QuizSettingsRepository? settings;
  final Map<String, int> expectedBytes;
  final String reciterId;
  final int bitrateKbps;

  @override
  Future<QuizAudioStorageState> state() async {
    final cached = await cache.entries(
      reciterId: reciterId,
      bitrateKbps: bitrateKbps,
    );
    final pending = {
      ...await queue.pendingGroups(),
      ...await queue.pendingGroups(purpose: _juzPurpose),
    };
    final requested = (await settings?.settings())?.downloadedJuz ?? const {};
    final wifi = await queue.hasWifi();
    QuizAudioLot stateOf(QuizAudioLotRefs lot) {
      final present = lot.refs.where(cached.containsKey).toList();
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
        requested: requested.any((number) => lot.level == _juzId(number)),
      );
    }

    return QuizAudioStorageState(
      usedBytes: await cache.usedBytes(),
      lots: lots.map(stateOf).toList(),
      juz: juz.map(stateOf).toList(),
      online: await queue.isOnline(),
      wifi: wifi,
    );
  }

  static const String _juzPurpose = 'juz';

  static String _juzId(int number) =>
      'juz-${number.toString().padLeft(2, '0')}';

  @override
  Future<void> downloadJuz(int juz, {required bool wifiOnly}) async {
    final id = _juzId(juz);
    final lot = this.juz.firstWhere((lot) => lot.level == id);
    final current = await settings?.settings();
    if (current != null) {
      await settings!.save(
        current.copyWith(downloadedJuz: {...current.downloadedJuz, juz}),
      );
    }
    final cached = await cache.entries(
      reciterId: reciterId,
      bitrateKbps: bitrateKbps,
    );
    await queue.enqueueGroup(
      keys: [
        for (final ref in lot.refs)
          if (!cached.containsKey(ref))
            QuizAudioKey(
              reciterId: reciterId,
              bitrateKbps: bitrateKbps,
              surah: int.parse(ref.split(':').first),
              ayah: int.parse(ref.split(':').last),
            ),
      ],
      groupId: id,
      purpose: _juzPurpose,
      priority: 20,
      wifiOnly: wifiOnly,
    );
  }

  @override
  Future<void> setWifiOnly(bool wifiOnly) async {
    await queue.setWifiOnly(wifiOnly);
    await queue.setWifiOnly(wifiOnly, purpose: _juzPurpose);
  }

  @override
  Future<int> removeListenedVerses() async {
    final kept = (await settings?.settings())?.downloadedJuz ?? const {};
    return cache.removeExcept(
      {
        for (final lot in lots) ...lot.refs,
        for (final lot in juz)
          if (kept.any((number) => lot.level == _juzId(number))) ...lot.refs,
      },
      reciterId: reciterId,
      bitrateKbps: bitrateKbps,
    );
  }

  @override
  Future<void> clear() async {
    await cache.clear();
    final current = await settings?.settings();
    if (current == null) return;
    await settings!.save(
      current.copyWith(downloadedJuz: const {}, offeredJuz: const {}),
    );
  }
}
