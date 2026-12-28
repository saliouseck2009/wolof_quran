import '../../domain/entities/audio_catalog.dart';
import '../../domain/entities/audio_mode.dart';
import 'audio_catalog_json.dart';

class AudioAvailabilityManifest {
  final int schemaVersion;
  final DateTime? generatedAt;
  final List<AudioReciterAvailabilityEntry> reciters;

  /// The voices besides the recordings of Imam Sarr, and his Wolof alone.
  final List<AudioArchive> archives;

  const AudioAvailabilityManifest({
    required this.schemaVersion,
    required this.generatedAt,
    required this.reciters,
    this.archives = const [],
  });

  AudioReciterAvailabilityEntry? reciterById(String reciterId) {
    try {
      return reciters.firstWhere((entry) => entry.id == reciterId);
    } catch (_) {
      return null;
    }
  }

  factory AudioAvailabilityManifest.fromJson(Map<String, dynamic> json) {
    if (json['reciters'] is! List) {
      throw const FormatException(
        'Invalid availability manifest: "reciters" must be a list',
      );
    }

    final rawSchemaVersion = json['schemaVersion'];
    final schemaVersion = rawSchemaVersion is int
        ? rawSchemaVersion
        : int.tryParse('$rawSchemaVersion') ?? 1;

    final rawGeneratedAt = json['generatedAt'];
    final generatedAt = rawGeneratedAt is String
        ? DateTime.tryParse(rawGeneratedAt)
        : null;

    final archives = archivesFromJson(json['reciters']);
    final voices = {for (final archive in archives) archive.id: archive};

    final reciters = <AudioReciterAvailabilityEntry>[];
    for (final entry in (json['reciters'] as List).whereType<Map>()) {
      final reciter = AudioReciterAvailabilityEntry.fromJson(
        entry.map((key, value) => MapEntry('$key', value)),
      );
      if (entry['content'] == null) {
        reciters.add(reciter);
        continue;
      }
      // A voice that could not be trusted is not there at all. A surah is
      // offered once it can be heard both ways.
      final voice = voices[reciter.id];
      if (voice == null) continue;
      final wolof = voices[wolofArchiveFor(voice.id)]?.surahs;
      reciters.add(
        AudioReciterAvailabilityEntry(
          id: reciter.id,
          catalogVersion: reciter.catalogVersion,
          availableSurahs: [
            for (final surah in voice.surahs.keys)
              if (wolof == null || wolof.containsKey(surah)) surah,
          ]..sort(),
        ),
      );
    }

    return AudioAvailabilityManifest(
      schemaVersion: schemaVersion,
      generatedAt: generatedAt,
      reciters: reciters,
      archives: archives,
    );
  }
}

class AudioReciterAvailabilityEntry {
  final String id;
  final int catalogVersion;
  final List<int> availableSurahs;

  const AudioReciterAvailabilityEntry({
    required this.id,
    required this.catalogVersion,
    required this.availableSurahs,
  });

  factory AudioReciterAvailabilityEntry.fromJson(Map<String, dynamic> json) {
    if ((json['id'] == null || '${json['id']}'.trim().isEmpty)) {
      throw const FormatException(
        'Invalid availability manifest: reciter id is missing',
      );
    }

    final rawCatalogVersion = json['catalogVersion'];
    final catalogVersion = rawCatalogVersion is int
        ? rawCatalogVersion
        : int.tryParse('$rawCatalogVersion') ?? 0;

    List<int> parseAvailableSurahs(dynamic raw) {
      if (raw is! List) {
        return const [];
      }
      final list =
          raw
              .map((item) => item is int ? item : int.tryParse('$item'))
              .whereType<int>()
              .where((value) => value > 0)
              .toSet()
              .toList()
            ..sort();
      return list;
    }

    return AudioReciterAvailabilityEntry(
      id: '${json['id']}',
      catalogVersion: catalogVersion,
      availableSurahs: parseAvailableSurahs(json['availableSurahs']),
    );
  }
}
