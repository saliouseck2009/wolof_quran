import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/audio_catalog.dart';
import '../../domain/entities/audio_mode.dart';
import '../models/audio_catalog_json.dart';

/// Keeps the last valid list of voices, so that the app works offline.
class AudioCatalogDataSource {
  static const String _key = 'audio_catalog_v1';

  AudioCatalog? _current;
  Future<AudioCatalog>? _loading;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Emits after a list that differs from the former one.
  Stream<void> get changes => _changes.stream;

  /// The names shown where nothing can be awaited. Empty before [load].
  String? nameOf(String reciterId) => _current?.byId(reciterId)?.name;

  /// The size of a surah, where nothing can be awaited.
  int? bytesOf(String archiveId, int surah) =>
      _current?.byId(archiveId)?.surahs[surah]?.bytes;

  Future<AudioCatalog> load() async => _current ?? await (_loading ??= _read());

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
    final former = await load();
    final ids = {for (final archive in received) archive.id};
    final catalog = AudioCatalog(
      isReceived: true,
      archives: [
        ...received,
        for (final archive in former.archives)
          if (!ids.contains(archive.id) && archive.id != wolofArchiveId)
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
