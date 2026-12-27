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
  final DefaultReciterConfig? Function()? _defaultReciter;
  final Stream<void>? _defaultReciterChanges;

  /// Whether a reciter has files on the phone.
  final Future<bool> Function(String reciterId)? _hasFiles;

  ReciterLocalDataSource({
    AudioCatalogDataSource? catalog,
    DefaultReciterConfig? Function()? defaultReciter,
    Stream<void>? defaultReciterChanges,
    Future<bool> Function(String reciterId)? hasFiles,
  }) : _catalog = catalog,
       _defaultReciter = defaultReciter,
       _defaultReciterChanges = defaultReciterChanges,
       _hasFiles = hasFiles;

  @override
  Stream<void> get changes =>
      MergeStream([?_catalog?.changes, ?_defaultReciterChanges]);

  /// Imam Sarr first, then the voices of the catalogue in its order, then
  /// those taken out of it that still have files to delete.
  @override
  Future<List<Reciter>> getReciters() async {
    final catalog = await _loadCatalog();
    final voices = [
      for (final archive in catalog.archives)
        if (archive.content == AudioArchiveContent.arabic) archive,
    ];
    return [
      Reciter(
        id: imamSarrId,
        name: 'Imam Sarr',
        arabicName: 'إمام سار',
        modes: _modesOf(imamSarrId, catalog),
      ),
      for (final voice in voices)
        if (!voice.isWithdrawn) _reciterOf(voice, catalog),
      for (final voice in voices)
        if (voice.isWithdrawn && (await _hasFiles?.call(voice.id) ?? false))
          _reciterOf(voice, catalog),
    ];
  }

  Reciter _reciterOf(AudioArchive voice, AudioCatalog catalog) => Reciter(
    id: voice.id,
    name: voice.name,
    arabicName: voice.arabicName,
    isAvailable: !voice.isWithdrawn,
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
    final hasWolof = catalog.byId(wolofArchiveId) != null;
    return [
      if (hasWolof && _isOffered(reciterId, catalog)) AudioMode.arabicAndWolof,
      AudioMode.arabicOnly,
    ];
  }

  Future<AudioCatalog> _loadCatalog() async =>
      await _catalog?.load() ?? const AudioCatalog();

  static bool _isOffered(String reciterId, AudioCatalog catalog) {
    if (reciterId == imamSarrId) return true;
    final voice = catalog.byId(reciterId);
    return voice != null &&
        voice.content == AudioArchiveContent.arabic &&
        !voice.isWithdrawn;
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
    final catalog = await _loadCatalog();
    final wanted = await _savedReciterId() ?? _defaultReciter?.call()?.id;
    return wanted != null && _isOffered(wanted, catalog) ? wanted : imamSarrId;
  }

  @override
  Future<void> setSelectedReciterId(String reciterId) async {
    try {
      // The mode offered with him at first is part of the choice.
      final mode = await modeOf(reciterId);
      final prefs = await SharedPreferences.getInstance();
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
    await prefs.setStringList(_modesKey, [
      for (final MapEntry(:key, :value) in modes.entries) '$key=${value.key}',
    ]);
  }
}
