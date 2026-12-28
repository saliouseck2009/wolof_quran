import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/audio_catalog.dart';
import '../../domain/entities/audio_mode.dart';
import '../models/audio_catalog_json.dart';

/// Keeps the last valid list of voices, so that the app works offline.
class AudioCatalogDataSource {
  AudioCatalogDataSource({
    bool Function(String archiveId)? isRemoved,
    Stream<void>? removals,
  }) : _isRemoved = isRemoved,
       _removals = removals;

  static const String _key = 'audio_catalog_v1';

  /// Whether Quran Foundation took this voice away: the app then acts as if it
  /// was no longer in the list.
  final bool Function(String archiveId)? _isRemoved;
  final Stream<void>? _removals;

  AudioCatalog? _current;
  Future<AudioCatalog>? _loading;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Emits after a list that differs from the former one.
  Stream<void> get changes => MergeStream([_changes.stream, ?_removals]);

  /// The names shown where nothing can be awaited. Empty before [load].
  String? nameOf(String reciterId) => _current?.byId(reciterId)?.name;

  /// The size of a surah, where nothing can be awaited.
  int? bytesOf(String archiveId, int surah) =>
      _current?.byId(archiveId)?.surahs[surah]?.bytes;

  Future<AudioCatalog> load() async {
    final catalog = await _received();
    final isRemoved = _isRemoved;
    if (isRemoved == null ||
        !catalog.archives.any((archive) => isRemoved(archive.id))) {
      return catalog;
    }
    return AudioCatalog(
      isReceived: catalog.isReceived,
      archives: [
        for (final archive in catalog.archives)
          isRemoved(archive.id) ? archive.withdrawn() : archive,
      ],
    );
  }

  Future<AudioCatalog> _received() async =>
      _current ?? await (_loading ??= _read());

  Future<AudioCatalog> _read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_key);
      if (stored != null) {
        return _current ??= AudioCatalog(
          isReceived: true,
          archives: archivesFromJson(jsonDecode(stored)),
        );
      }
    } catch (e) {
      log('Audio catalogue not read: $e');
    }
    return _current ??= const AudioCatalog();
  }

  /// Takes a list just received. A voice that is no longer in it is kept as
  /// withdrawn: its name is needed to delete its files.
  Future<void> save(List<AudioArchive> received) async {
    final former = await _received();
    final ids = {for (final archive in received) archive.id};
    final catalog = AudioCatalog(
      isReceived: true,
      archives: [
        ...received,
        for (final archive in former.archives)
          if (!ids.contains(archive.id) && !isWolofArchive(archive.id))
            archive.withdrawn(),
      ],
    );
    if (catalog == former) return;
    _current = catalog;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(archivesToJson(catalog.archives)));
    } catch (e) {
      log('Audio catalogue not stored: $e');
    }
    _changes.add(null);
  }
}
