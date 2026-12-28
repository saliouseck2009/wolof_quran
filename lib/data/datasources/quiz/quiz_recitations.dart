import 'package:quran/quran.dart' as quran;

import '../../models/recitation_answer.dart';
import '../audio_catalog_data_source.dart';
import '../recitation_keeper.dart';
import '../recitation_service_data_source.dart';
import 'quiz_audio_cache.dart';

/// The recitation heard in the quiz, under the rules of Quran Foundation: see
/// `docs/quiz/PROPOSITION-QURAN-FOUNDATION.md`.
class QuizRecitations implements RecitationHolder {
  QuizRecitations({
    required RecitationKeeper keeper,
    required RecitationServiceDataSource service,
    required AudioCatalogDataSource catalog,
    required Future<Set<int>> Function() chosenJuz,
  }) : _keeper = keeper,
       _service = service,
       _catalog = catalog,
       _chosenJuz = chosenJuz;

  static const String reciterId = 'husary';
  static const int bitrateKbps = 64;

  /// While neither the catalogue nor our server gave another one.
  static const String _verseUrl =
      'https://mirrors.quranicaudio.com/everyayah/Husary_64kbps/'
      '{surah}{ayah}.mp3';

  /// The size of each verse in the `audio` pack. The content of before
  /// Al-Husary only has those of the former voice, 2.7 times lighter.
  static Map<String, int> sizesIn(Map<String, dynamic> pack) {
    final sizes = pack['tailles_$reciterId'] as Map?;
    final former = pack['tailles_basfar_32'] as Map? ?? const {};
    return {
      if (sizes != null)
        for (final MapEntry(:key, :value) in sizes.entries) '$key': value as int
      else
        for (final MapEntry(:key, :value) in former.entries)
          '$key': ((value as int) * 2.7).round(),
    };
  }

  final RecitationKeeper _keeper;
  final RecitationServiceDataSource _service;
  final AudioCatalogDataSource _catalog;

  /// The juz downloaded on purpose.
  final Future<Set<int>> Function() _chosenJuz;

  late final QuizAudioCache cache;

  /// Fetches again what changed in the juz downloaded on purpose.
  late final Future<void> Function() fetchChosen;

  /// The address of a verse, null when it was taken away.
  Future<String?> addressOf(int surah, int ayah) async {
    final voice = (await _catalog.load()).byId(reciterId);
    if ((voice?.isWithdrawn ?? false) || _service.isRemoved(reciterId)) {
      return null;
    }
    return foundationVerse(
      surah,
      ayah,
      verseUrl: voice?.verseUrl ?? _verseUrl,
      state: _service.stateOf(reciterId),
    );
  }

  Future<bool> isAllowed(QuizAudioEntry entry) async {
    final QuizAudioKey(:surah, :ayah) = entry.key;
    // Another voice: the quiz had one before Al-Husary.
    if (entry.key.reciterId != reciterId ||
        entry.source != await addressOf(surah, ayah)) {
      return false;
    }
    final isKept =
        (_keeper.keepsListened ?? false) || await _isChosen(surah, ayah);
    return _keeper.isAllowed(
      reciterId,
      entry.arrived,
      isKept: isKept,
      verseUrl: _verseUrl,
    );
  }

  Future<bool> _isChosen(int surah, int ayah) async =>
      (await _chosenJuz()).contains(quran.getJuzNumber(surah, ayah));

  @override
  Future<bool> hasFiles() async => !await cache.isEmpty();

  @override
  Future<void> sweep() async {
    var isChanged = false;
    for (final (:key, :source, arrived: _) in await cache.sweep()) {
      final QuizAudioKey(:surah, :ayah) = key;
      if (!await _isChosen(surah, ayah)) continue;
      final address = await addressOf(surah, ayah);
      isChanged = isChanged || address != null && address != source;
    }
    if (isChanged) await fetchChosen();
  }
}
