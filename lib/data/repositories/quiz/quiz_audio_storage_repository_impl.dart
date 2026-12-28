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

  const QuizAudioLotRefs({required this.level, required this.refs});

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
    this.isOffered,
    this.applyKeeping,
  });

  /// Whether a verse still exists in the voice. It does, when null.
  final Future<bool> Function(int surah, int ayah)? isOffered;

  /// See `RecitationKeeper.sweep`.
  final Future<void> Function()? applyKeeping;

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
    Future<QuizAudioLot> stateOf(QuizAudioLotRefs lot) async {
      final refs = await _offered(lot);
      final present = refs.where(cached.containsKey).toList();
      final waitsForWifi = pending[lot.level];
      return QuizAudioLot(
        level: lot.level,
        verseCount: refs.length,
        cachedVerses: present.length,
        totalBytes: refs.fold(0, (sum, ref) => sum + (expectedBytes[ref] ?? 0)),
        cachedBytes: present.fold(0, (sum, ref) => sum + cached[ref]!),
        pending: waitsForWifi != null,
        waitingWifi: waitsForWifi == true && !wifi,
        requested: requested.any((number) => lot.level == _juzId(number)),
      );
    }

    // Nothing is left of them when the voice was taken away.
    Future<List<QuizAudioLot>> statesOf(List<QuizAudioLotRefs> lots) async => [
      for (final lot in lots)
        if (await stateOf(lot) case final state when state.verseCount > 0)
          state,
    ];

    return QuizAudioStorageState(
      usedBytes: await cache.usedBytes(),
      lots: await statesOf(lots),
      juz: await statesOf(juz),
      online: await queue.isOnline(),
      wifi: wifi,
    );
  }

  Future<List<String>> _offered(QuizAudioLotRefs lot) async => [
    for (final ref in lot.refs)
      if (await _isOffered(ref)) ref,
  ];

  Future<bool> _isOffered(String ref) async {
    final [surah, ayah] = ref.split(':').map(int.parse).toList();
    return await isOffered?.call(surah, ayah) ?? true;
  }

  /// Fetches what is missing of the juz downloaded on purpose.
  Future<void> fetchChosen({required bool wifiOnly}) async {
    final chosen = (await settings?.settings())?.downloadedJuz ?? const {};
    for (final number in chosen) {
      await downloadJuz(number, wifiOnly: wifiOnly);
    }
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
        for (final ref in await _offered(lot))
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
  Future<void> removeListenedVerses() async => applyKeeping?.call();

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
