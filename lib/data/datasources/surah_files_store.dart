import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart' show getCrc32;
import 'package:path/path.dart' as p;
import 'package:quran/quran.dart' as quran;

import '../../core/utils/mp3_duration_parser.dart';
import 'verse_archive_data_source.dart';

/// A verse on the phone. [url] and [arrived] are known for the voices of Quran
/// Foundation: the address a file came from says whether it is still the right
/// one, and its date how long it may stay.
typedef StoredVerse = ({
  int bytes,
  int crc,
  int? milliseconds,
  String? url,
  DateTime? arrived,
});

/// What a folder of verses holds, and what it should: see
/// `docs/quiz/PROPOSITION-ECOUTE-SANS-TELECHARGER.md`, contract 2.
class SurahManifest {
  const SurahManifest({
    this.source,
    this.archive,
    this.version,
    this.verses = const {},
    this.expected = const {},
    this.keepFor = const {},
  });

  /// The address and the content of the archive its verses come from. Two
  /// versions are never mixed.
  final String? source;
  final String? archive;

  /// The version of the catalogue, for the voices that have one.
  final int? version;
  final Map<int, StoredVerse> verses;

  /// Every verse of the archive, its introduction included.
  final Set<int> expected;

  /// The reciters for whom the person chose « Télécharger ». Empty: the app
  /// fetched it by itself, and may take it back.
  final Set<String> keepFor;

  /// Worked out, never written.
  bool get isComplete =>
      expected.isNotEmpty && expected.every(verses.containsKey);

  /// Whether its files came from Quran Foundation.
  bool get isFoundation => verses.values.any((verse) => verse.url != null);

  SurahManifest copyWith({
    Map<int, StoredVerse>? verses,
    Set<String>? keepFor,
  }) => SurahManifest(
    source: source,
    archive: archive,
    version: version,
    verses: verses ?? this.verses,
    expected: expected,
    keepFor: keepFor ?? this.keepFor,
  );

  Map<String, Object?> toJson() => {
    'schema': 1,
    'source': ?source,
    'archive': ?archive,
    'version': ?version,
    'verses': {
      for (final MapEntry(:key, :value) in verses.entries)
        '$key': [
          value.bytes,
          value.crc,
          value.milliseconds,
          if (value.url case final url?) ...[
            url,
            value.arrived?.millisecondsSinceEpoch,
          ],
        ],
    },
    'expected': expected.toList()..sort(),
    'keepFor': keepFor.toList()..sort(),
  };

  /// Null for a damaged file: the folder is then read again verse by verse.
  static SurahManifest? fromJson(Object? json) {
    try {
      if (json is! Map || json['schema'] != 1) return null;
      return SurahManifest(
        source: json['source'] as String?,
        archive: json['archive'] as String?,
        version: json['version'] as int?,
        verses: {
          for (final MapEntry(:key, :value) in (json['verses'] as Map).entries)
            int.parse(key as String): (
              bytes: (value as List)[0] as int,
              crc: value[1] as int,
              milliseconds: value[2] as int?,
              url: value.length > 3 ? value[3] as String : null,
              arrived: value.length > 3 && value[4] != null
                  ? DateTime.fromMillisecondsSinceEpoch(value[4] as int)
                  : null,
            ),
        },
        expected: {...(json['expected'] as List).cast<int>()},
        keepFor: {...(json['keepFor'] as List).cast<String>()},
      );
    } on TypeError {
      return null;
    } on FormatException {
      return null;
    } on RangeError {
      return null;
    }
  }
}

/// The folders of verses that have a manifest: what the app fetched by itself,
/// and what was downloaded since. One write at a time in each folder, and each
/// starts from the last manifest.
class SurahFilesStore {
  SurahFilesStore(this._pathOf, {DateTime Function() now = DateTime.now})
    : _now = now;

  final DateTime Function() _now;

  static const String manifestName = 'manifest.json';

  /// The folder of a surah of an archive.
  final Future<String> Function(String archiveId, int surah) _pathOf;

  final Map<(String, int), Future<void>> _pending = {};

  /// Folders whose files were compared with their manifest since the launch.
  final Set<(String, int)> _checked = {};

  /// The last manifest of each folder: only this class writes them.
  final Map<(String, int), SurahManifest> _known = {};

  static String fileName(int surah, int ayah) =>
      '${'$surah'.padLeft(3, '0')}-${'$ayah'.padLeft(3, '0')}.mp3';

  Future<String> pathOf(String archiveId, int surah, int ayah) async =>
      p.join(await _pathOf(archiveId, surah), fileName(surah, ayah));

  /// Runs [work] once nobody else touches this folder.
  Future<T> alone<T>(
    String archiveId,
    int surah,
    Future<T> Function(String folder) work,
  ) {
    final key = (archiveId, surah);
    final result = (_pending[key] ?? Future<void>.value()).then(
      (_) async => work(await _pathOf(archiveId, surah)),
    );
    final done = result.then<void>((_) {}, onError: (_) {});
    _pending[key] = done;
    done.whenComplete(() {
      if (identical(_pending[key], done)) _pending.remove(key);
    });
    return result;
  }

  /// The same, for a [work] that puts other files in the folder, or deletes
  /// it: its manifest is read again.
  Future<T> replacing<T>(
    String archiveId,
    int surah,
    Future<T> Function(String folder) work,
  ) => alone(archiveId, surah, (folder) async {
    try {
      return await work(folder);
    } finally {
      _known.remove((archiveId, surah));
    }
  });

  /// Null for a folder that has none: an older download, or nothing at all.
  Future<SurahManifest?> read(String archiveId, int surah) =>
      alone(archiveId, surah, (folder) => _read((archiveId, surah), folder));

  /// The verses of an older download. Empty for a folder that has a manifest.
  Future<Set<int>> versesWithoutManifest(String archiveId, int surah) =>
      alone(archiveId, surah, (folder) async {
        final directory = Directory(folder);
        if (!directory.existsSync() ||
            File(p.join(folder, manifestName)).existsSync()) {
          return const {};
        }
        return {
          for (final file in directory.listSync().whereType<File>())
            if (ayahOf(p.basename(file.path)) case final ayah?
                when file.lengthSync() > 0)
              ayah,
        };
      });

  Future<SurahManifest?> _read((String, int) key, String folder) async {
    final file = File(p.join(folder, manifestName));
    if (!file.existsSync()) {
      _known.remove(key);
      return null;
    }
    if (_known[key] case final known?) return known;
    SurahManifest? manifest;
    try {
      manifest = SurahManifest.fromJson(jsonDecode(await file.readAsString()));
    } on FormatException {
      manifest = null;
    }
    if (manifest == null) return const SurahManifest();
    return _known[key] = _checked.add(key)
        ? await _repaired(key.$2, folder, manifest)
        : manifest;
  }

  /// After a launch: an app killed while it wrote leaves a file without its
  /// line, and the phone may have lost one that has its own.
  Future<SurahManifest> _repaired(
    int surah,
    String folder,
    SurahManifest manifest,
  ) async {
    final sizes = <int, int>{};
    for (final file in Directory(folder).listSync().whereType<File>()) {
      final name = p.basename(file.path);
      final ayah = ayahOf(name);
      final isHalfWritten = name.endsWith('.part');
      if (ayah == null && !isHalfWritten) continue;
      final line = manifest.verses[ayah];
      if (!isHalfWritten && line != null) {
        sizes[ayah!] = file.lengthSync();
        continue;
      }
      try {
        file.deleteSync();
      } on FileSystemException catch (e) {
        log('Audio file $name left as it is: $e');
      }
    }
    final present = {
      for (final MapEntry(:key, :value) in manifest.verses.entries)
        if (sizes[key] == value.bytes) key: value,
    };
    if (present.length == manifest.verses.length) return manifest;
    final repaired = manifest.copyWith(verses: present);
    await _write(folder, repaired);
    return repaired;
  }

  /// `002-255.mp3` gives 255, as everywhere in the app.
  static int? ayahOf(String fileName) {
    if (p.extension(fileName).toLowerCase() != '.mp3') return null;
    final parts = p.basenameWithoutExtension(fileName).split('-');
    return parts.length == 2 ? int.tryParse(parts[1]) : null;
  }

  /// Before the first verse of an archive comes. What is there stays when it
  /// is the same in [index]. A verse of another version loses its line: its
  /// file, which the player may hold, stays until the new one takes its place.
  ///
  /// A folder without a manifest is an older download, for [keepFor].
  Future<SurahManifest> begin(
    String archiveId,
    int surah,
    ArchiveIndex index, {
    int? version,
    Set<String> keepFor = const {},
  }) => alone(archiveId, surah, (folder) async {
    final former = await _read((archiveId, surah), folder);
    _checked.add((archiveId, surah));
    if (former != null &&
        former.archive == index.fingerprint &&
        former.version == version) {
      return former;
    }
    Directory(folder).createSync(recursive: true);
    // Nothing is known of an older download, nor after a damaged manifest.
    final found = former == null || former.expected.isEmpty
        ? await _adoptAside(folder, surah)
        : former.verses;
    final verses = {
      for (final MapEntry(:key, :value) in found.entries)
        if (_isSame(value, index.verses[key])) key: value,
    };
    final manifest = SurahManifest(
      source: index.url,
      archive: index.fingerprint,
      version: version,
      verses: verses,
      expected: index.verses.keys.toSet(),
      keepFor: former?.keepFor ?? keepFor,
    );
    await _put((archiveId, surah), folder, manifest);
    // What Quran Foundation changed or took away does not wait.
    if (index.verses.values.any((verse) => verse.crc == null)) {
      _deleteVerses(folder, surah, {...found.keys}..removeAll(verses.keys));
    }
    return manifest;
  });

  static bool _isSame(StoredVerse stored, ArchivedVerse? online) =>
      online != null &&
      (online.crc == null
          ? stored.url == online.url
          : stored.crc == online.crc);

  static void _deleteVerses(String folder, int surah, Set<int> ayahs) {
    for (final ayah in ayahs) {
      final file = File(p.join(folder, fileName(surah, ayah)));
      if (file.existsSync()) file.deleteSync();
    }
  }

  /// Deletes some verses of a surah, and its folder with the last one. Null
  /// when it has no manifest.
  ///
  /// With [giveUp], the person's « Télécharger » no longer holds.
  Future<SurahManifest?> deleteVerses(
    String archiveId,
    int surah,
    bool Function(StoredVerse verse) isOver, {
    bool giveUp = false,
  }) => alone(archiveId, surah, (folder) async {
    final manifest = await _read((archiveId, surah), folder);
    if (manifest == null) return null;
    final verses = {
      for (final MapEntry(:key, :value) in manifest.verses.entries)
        if (!isOver(value)) key: value,
    };
    final isUnchanged = verses.length == manifest.verses.length;
    if (isUnchanged && !(giveUp && manifest.keepFor.isNotEmpty)) {
      return manifest;
    }
    final changed = manifest.copyWith(
      verses: verses,
      keepFor: giveUp ? const {} : null,
    );
    if (verses.isEmpty && changed.keepFor.isEmpty) {
      try {
        await _deleteAside(folder);
      } finally {
        _known.remove((archiveId, surah));
        _checked.remove((archiveId, surah));
      }
      return changed;
    }
    // The lines first: a file without its own is deleted at the next launch.
    await _put((archiveId, surah), folder, changed);
    _deleteVerses(
      folder,
      surah,
      {...manifest.verses.keys}..removeAll(verses.keys),
    );
    return changed;
  });

  /// Writes a verse, already checked, under another name first: nobody can
  /// play half a file.
  Future<StoredVerse> save(
    String archiveId,
    int surah,
    ArchivedVerse verse,
    Uint8List bytes, {
    required String archive,
  }) => alone(archiveId, surah, (folder) async {
    final manifest = await _read((archiveId, surah), folder);
    if (manifest == null || manifest.archive != archive) {
      // Deleted, or replaced by another version, while it was coming.
      throw const ArchiveChanged();
    }
    final target = File(p.join(folder, fileName(surah, verse.ayah)));
    await writeWhole(target, bytes);
    final stored = (
      bytes: bytes.length,
      crc: verse.crc ?? getCrc32(bytes),
      milliseconds: Mp3DurationParser.parseDurationMs(bytes, bytes.length),
      url: verse.crc == null ? verse.url : null,
      arrived: verse.crc == null ? _now() : null,
    );
    await _put(
      (archiveId, surah),
      folder,
      manifest.copyWith(verses: {...manifest.verses, verse.ayah: stored}),
    );
    return stored;
  });

  /// Changes who keeps a surah that has a manifest. Null when it has none.
  Future<SurahManifest?> updateKeepFor(
    String archiveId,
    int surah,
    Set<String> Function(Set<String> former) change,
  ) => alone(archiveId, surah, (folder) async {
    final manifest = await _read((archiveId, surah), folder);
    if (manifest == null) return null;
    final keepFor = change({...manifest.keepFor});
    if (keepFor.length == manifest.keepFor.length &&
        keepFor.containsAll(manifest.keepFor)) {
      return manifest;
    }
    final changed = manifest.copyWith(keepFor: keepFor);
    await _put((archiveId, surah), folder, changed);
    return changed;
  });

  /// What a surah the app fetched by itself takes, and when it last changed.
  /// Null for a chosen download, and for anything without a manifest.
  Future<({int bytes, DateTime changed})?> fetchedAlone(
    String archiveId,
    int surah,
  ) => alone(archiveId, surah, (folder) async {
    final manifest = await _read((archiveId, surah), folder);
    if (manifest == null || manifest.keepFor.isNotEmpty) return null;
    return (
      bytes: manifest.verses.values.fold(0, (sum, verse) => sum + verse.bytes),
      changed: File(p.join(folder, manifestName)).lastModifiedSync(),
    );
  });

  /// Deletes a surah the app fetched by itself. Returns false when it stays:
  /// it was chosen meanwhile, or is needed ([unless]).
  Future<bool> deleteFetched(
    String archiveId,
    int surah, {
    required bool Function() unless,
  }) => alone(archiveId, surah, (folder) async {
    final manifest = await _read((archiveId, surah), folder);
    if (manifest == null || manifest.keepFor.isNotEmpty || unless()) {
      return false;
    }
    try {
      await _deleteAside(folder);
    } finally {
      // Read again if some files could not be deleted.
      _known.remove((archiveId, surah));
      _checked.remove((archiveId, surah));
    }
    return true;
  });

  /// The manifest goes last: files left alone would look like an older
  /// download if the app was killed meanwhile.
  static Future<void> _deleteAside(String folder) => Isolate.run(() {
    for (final entity in Directory(folder).listSync()) {
      if (p.basename(entity.path) != manifestName) {
        entity.deleteSync(recursive: true);
      }
    }
    Directory(folder).deleteSync(recursive: true);
  });

  /// The manifest of files that were extracted whole in [folder], which is not
  /// in its place yet.
  static Future<void> describe(
    String folder,
    int surah, {
    required String source,
    int? version,
    required Set<String> keepFor,
  }) async {
    final verses = await _adoptAside(folder, surah);
    await _write(
      folder,
      SurahManifest(
        source: source,
        version: version,
        verses: verses,
        expected: {
          ...verses.keys,
          for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) ayah,
        },
        keepFor: keepFor,
      ),
    );
  }

  static Future<Map<int, StoredVerse>> _adoptAside(String folder, int surah) =>
      Isolate.run(() => _adopt(folder, surah));

  /// The verses of a folder, under the names the app gives them.
  static Map<int, StoredVerse> _adopt(String folder, int surah) {
    final verses = <int, StoredVerse>{};
    for (final file in Directory(folder).listSync().whereType<File>()) {
      final ayah = ayahOf(p.basename(file.path));
      if (ayah == null) continue;
      final bytes = file.readAsBytesSync();
      if (bytes.isEmpty) continue;
      final target = p.join(folder, fileName(surah, ayah));
      if (file.path != target) {
        if (File(target).existsSync()) continue;
        file.renameSync(target);
      }
      verses[ayah] = (
        bytes: bytes.length,
        crc: getCrc32(bytes),
        milliseconds: Mp3DurationParser.parseDurationMs(bytes, bytes.length),
        url: null,
        arrived: null,
      );
    }
    return verses;
  }

  Future<void> _put(
    (String, int) key,
    String folder,
    SurahManifest manifest,
  ) async {
    await _write(folder, manifest);
    _known[key] = manifest;
  }

  static Future<void> _write(String folder, SurahManifest manifest) =>
      writeWhole(
        File(p.join(folder, manifestName)),
        utf8.encode(jsonEncode(manifest.toJson())),
      );

  /// Under another name first: a file is there whole, or not at all.
  static Future<void> writeWhole(File target, List<int> bytes) async {
    final part = File('${target.path}.part');
    try {
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(target.path);
    } catch (_) {
      try {
        if (part.existsSync()) part.deleteSync();
      } on FileSystemException {
        // Deleted at the next launch.
      }
      rethrow;
    }
  }
}
