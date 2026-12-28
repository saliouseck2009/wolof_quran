import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/default_reciter_config.dart';
import '../../domain/entities/audio_catalog.dart';
import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/reciter.dart';
import '../datasources/reciter_data_source.dart';
import 'audio_catalog_data_source.dart';
import 'wolof_only_audio_data_source.dart';

/// Local implementation of ReciterDataSource using SharedPreferences
class ReciterLocalDataSource implements ReciterDataSource {
  static const String _selectedReciterKey = 'selected_reciter_id';

  /// `basfar=arabic`: the mode chosen for each reciter.
  static const String _modesKey = 'audio_reciter_modes';

  final AudioCatalogDataSource? _catalog;

  /// Set for someone who listened to the recordings of Imam Sarr with the
  /// Arabic: they stay offered to them, whatever they choose next.
  static const String firstRecordingsKey = 'audio_first_recordings';

  final DefaultReciterConfig? Function()? _defaultReciter;

  /// Whether the Quran and the Wolof are offered as separate recordings.
  final bool Function() _isOpen;
  final Stream<void>? _openChanges;
  final Stream<void>? _defaultReciterChanges;

  /// Whether a reciter has files on the phone.
  final Future<bool> Function(String reciterId)? _hasFiles;

  ReciterLocalDataSource({
    AudioCatalogDataSource? catalog,
    DefaultReciterConfig? Function()? defaultReciter,
    Stream<void>? defaultReciterChanges,
    Future<bool> Function(String reciterId)? hasFiles,
    bool Function() isOpen = _isClosed,
    Stream<void>? openChanges,
  }) : _isOpen = isOpen,
       _openChanges = openChanges,
       _catalog = catalog,
       _defaultReciter = defaultReciter,
       _defaultReciterChanges = defaultReciterChanges,
       _hasFiles = hasFiles;

  static bool _isClosed() => false;

  @override
  Stream<void> get changes =>
      MergeStream([?_catalog?.changes, ?_defaultReciterChanges, ?_openChanges]);

  /// Whether this person never had the recordings of Imam Sarr with the
  /// Arabic, and hears the Quran and the Wolof as separate recordings.
  Future<bool> isSeparate() async =>
      !await _hasFirstRecordings() &&
      (await _savedReciterId() != null || await _firstVoice() != null);

  /// Version 1.4.1 wrote Imam Sarr down at its first launch.
  Future<bool> _hasFirstRecordings() async {
    if (await _savedReciterId() == imamSarrId) return true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(firstRecordingsKey) ?? false) return true;
    } catch (_) {
      // Then its files tell.
    }
    return await _hasFiles?.call(imamSarrId) ?? false;
  }

  /// The voice offered at first to a new user, null while none is.
  Future<String?> _firstVoice() async {
    if (!_isOpen()) return null;
    final catalog = await _loadCatalog();
    final voice = catalog.archives
        .where((archive) => _isVoice(archive) && !archive.isWithdrawn)
        .firstOrNull;
    if (voice == null) return null;
    final wanted = _defaultReciter?.call()?.id;
    if (wanted == imamSarrId) return wolofArchiveId;
    return wanted != null && _isOffered(wanted, catalog) ? wanted : voice.id;
  }

  static bool _isVoice(AudioArchive archive) =>
      archive.content == AudioArchiveContent.arabic;

  @override
  Future<String> imamId() async =>
      await isSeparate() ? wolofArchiveId : imamSarrId;

  /// Imam Sarr first, then the voices of the catalogue in its order, then
  /// those taken out of it that still have files to delete.
  ///
  /// Once the separate recordings are no longer offered, a voice stays for
  /// those who chose it or downloaded it.
  @override
  Future<List<Reciter>> getReciters() async {
    final catalog = await _loadCatalog();
    final voices = [
      for (final archive in catalog.archives)
        if (_isVoice(archive)) archive,
    ];
    final isOpen = _isOpen();
    final selected = await getSelectedReciterId();
    final isWolofOffered = await isSeparate() && await _firstVoice() != null;
    return [
      if (isWolofOffered || selected == wolofArchiveId)
        _imamSarr(wolofArchiveId, catalog),
      if (!isWolofOffered) _imamSarr(imamSarrId, catalog),
      for (final voice in voices)
        if (!voice.isWithdrawn &&
            (isOpen ||
                voice.id == selected ||
                (await _hasFiles?.call(voice.id) ?? false)))
          _reciterOf(voice, catalog),
      for (final voice in voices)
        if (voice.isWithdrawn && (await _hasFiles?.call(voice.id) ?? false))
          _reciterOf(voice, catalog),
    ];
  }

  Reciter _imamSarr(String id, AudioCatalog catalog) => Reciter(
    id: id,
    name: 'Imam Sarr',
    arabicName: 'إمام سار',
    modes: _modesOf(id, catalog),
  );

  Reciter _reciterOf(AudioArchive voice, AudioCatalog catalog) => Reciter(
    id: voice.id,
    name: voice.name,
    arabicName: voice.arabicName,
    isAvailable: !voice.isWithdrawn,
    isClosed: !voice.isWithdrawn && !_isOpen(),
    modes: _modesOf(voice.id, catalog),
    allowVideoExport: voice.allowVideoExport,
  );

  List<AudioMode> _modesOf(String reciterId, AudioCatalog catalog) {
    if (reciterId == imamSarrId) {
      return [
        AudioMode.arabicAndWolof,
        if (WolofOnlyAudioDataSource.hasCuts(imamSarrId)) AudioMode.wolofOnly,
      ];
    }
    if (reciterId == wolofArchiveId) return const [AudioMode.wolofOnly];
    final hasWolof = catalog.byId(wolofArchiveFor(reciterId)) != null;
    return [
      if (hasWolof && _isOffered(reciterId, catalog)) AudioMode.arabicAndWolof,
      AudioMode.arabicOnly,
    ];
  }

  Future<AudioCatalog> _loadCatalog() async =>
      await _catalog?.load() ?? const AudioCatalog();

  static bool _isOffered(String reciterId, AudioCatalog catalog) {
    if (reciterId == imamSarrId || reciterId == wolofArchiveId) return true;
    final voice = catalog.byId(reciterId);
    return voice != null && _isVoice(voice) && !voice.isWithdrawn;
  }

  @override
  Future<Reciter?> getReciterById(String id) async {
    for (final reciter in await getReciters()) {
      if (reciter.id == id) return reciter;
    }
    return null;
  }

  Future<String?> _savedReciterId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_selectedReciterKey);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String> getSelectedReciterId() async {
    final saved = await _savedReciterId();
    if (saved != null) {
      return _isOffered(saved, await _loadCatalog()) ? saved : imamSarrId;
    }
    if (await _hasFirstRecordings()) return imamSarrId;
    return await _firstVoice() ?? imamSarrId;
  }

  @override
  Future<void> setSelectedReciterId(String reciterId) async {
    try {
      // The mode offered with him at first is part of the choice.
      final mode = await modeOf(reciterId);
      final prefs = await SharedPreferences.getInstance();
      if (reciterId != imamSarrId && await _hasFirstRecordings()) {
        await prefs.setBool(firstRecordingsKey, true);
      }
      await prefs.setString(_selectedReciterKey, reciterId);
      if (mode != AudioMode.arabicAndWolof) await setMode(reciterId, mode);
    } catch (_) {
      // Ignore persistence failure and keep in-memory selection flow alive.
    }
  }

  @override
  Future<void> keepSelection() async {
    if (await _savedReciterId() != null) return;
    await setSelectedReciterId(await getSelectedReciterId());
  }

  @override
  Future<String?> takeWithdrawnSelection() async {
    final saved = await _savedReciterId();
    if (saved == null) return null;
    final catalog = await _loadCatalog();
    // Before the first list, a reciter is only unknown: the phone may have
    // just been restored.
    if (!catalog.isReceived || _isOffered(saved, catalog)) return null;
    await setSelectedReciterId(imamSarrId);
    return catalog.byId(saved)?.name ?? saved;
  }

  @override
  Future<AudioMode> modeOf(String reciterId) async {
    final modes = _modesOf(reciterId, await _loadCatalog());
    final chosen = (await _savedModes())[reciterId];
    if (chosen != null && modes.contains(chosen)) return chosen;
    final offered = _defaultReciter?.call();
    if (chosen == null &&
        offered != null &&
        offered.id == reciterId &&
        modes.contains(offered.mode) &&
        await _savedReciterId() == null) {
      return offered.mode!;
    }
    return modes.first;
  }

  Future<Map<String, AudioMode>> _savedModes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final modes = <String, AudioMode>{};
      for (final entry in prefs.getStringList(_modesKey) ?? const <String>[]) {
        final at = entry.indexOf('=');
        final mode = at < 0 ? null : AudioMode.fromKey(entry.substring(at + 1));
        if (mode != null) modes[entry.substring(0, at)] = mode;
      }
      return modes;
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<void> setMode(String reciterId, AudioMode mode) async {
    final modes = {...await _savedModes(), reciterId: mode};
    final prefs = await SharedPreferences.getInstance();
    // The way to hear a reciter is a choice of this reciter too.
    if (await _savedReciterId() == null &&
        reciterId == await getSelectedReciterId()) {
      await prefs.setString(_selectedReciterKey, reciterId);
    }
    await prefs.setStringList(_modesKey, [
      for (final MapEntry(:key, :value) in modes.entries) '$key=${value.key}',
    ]);
  }
}
