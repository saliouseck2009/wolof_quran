import 'package:flutter/foundation.dart' show compute;
import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:developer';
import 'dart:isolate';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:quran/quran.dart' as quran;
import '../../core/services/verse_video_builder.dart';
import '../../core/utils/mp3_duration_parser.dart';
import '../../domain/entities/audio_catalog.dart';
import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/surah_audio_status.dart';
import '../../domain/entities/ayah_audio.dart';
import '../datasources/audio_data_source.dart';
import 'audio_catalog_data_source.dart';
import 'corrected_audio_data_source.dart';

/// Local implementation of AudioDataSource for downloading and managing audio files
class AudioLocalDataSource implements AudioDataSource {
  final Dio _dio;

  /// Where the other voices than the recordings of Imam Sarr are.
  final AudioCatalogDataSource? _catalog;
  static const String _baseUrl =
      'https://github.com/saliouseck2009/algo-practice/raw/refs/heads/main';

  /// In the documents of the app, and out of the backup of the phone.
  static const String folderName = 'quran_audio';
  static const String _statusFileName = 'download_status.json';
  static const String _durationCacheFileName = 'durations_v1.json';
  static const int _durationCacheSchemaVersion = 1;

  /// Folders next to the one of a surah, while its files are being replaced:
  /// the files being prepared, then complete and verified, and the former
  /// ones until the new ones are in place.
  static const String _preparingSuffix = '.new';
  static const String _readySuffix = '.ready';
  static const String _replacedSuffix = '.old';

  Future<void> _warmupChain = Future<void>.value();

  /// Whether the player holds files of a surah, which must stay in place.
  final bool Function(String reciterId, int surahNumber)? _isInUse;

  /// Folders of the surahs whose verified files wait for the player.
  final Map<String, (String, int)> _waiting = {};
  Future<void>? _interruptedFinished;

  AudioLocalDataSource(
    this._dio, {
    AudioCatalogDataSource? catalog,
    bool Function(String reciterId, int surahNumber)? isInUse,
  }) : _catalog = catalog,
       _isInUse = isInUse;

  /// The files already there keep working until the new ones are complete:
  /// the archive is extracted next to them, then both folders are swapped. A
  /// download that fails leaves them as they were.
  @override
  Future<void> downloadSurahAudio(
    String reciterId,
    int surahNumber, {
    Function(double progress)? onProgress,
  }) async {
    await finishInterruptedReplacements();
    final replacing = await isSurahAudioDownloaded(reciterId, surahNumber);
    final surahPath = await getSurahAudioPath(reciterId, surahNumber);
    final preparing = Directory('$surahPath$_preparingSuffix');
    final ready = Directory('$surahPath$_readySuffix');
    File? zipFile;

    try {
      // Create URL for the ZIP file
      final surahString = surahNumber.toString().padLeft(3, '0');
      final AudioArchive? archive;
      if (reciterId == imamSarrId || _catalog == null) {
        archive = null;
      } else {
        archive = (await _catalog.load()).byId(reciterId);
        if (archive?.surahs[surahNumber] == null) {
          throw StateError('Surah $surahNumber of $reciterId is not online');
        }
      }
      final url =
          archive?.urlOf(surahNumber) ??
          '$_baseUrl/$reciterId/$surahString.zip';

      await _deleteDirectory(preparing);
      preparing.createSync(recursive: true);

      // Download the ZIP file
      final tempDir = await getTemporaryDirectory();
      final zipFilePath = p.join(tempDir.path, '${reciterId}_$surahString.zip');
      zipFile = File(zipFilePath);

      await _dio.download(
        url,
        zipFilePath,
        onReceiveProgress: (received, total) {
          if (total != -1 && onProgress != null) {
            final progress = received / total;
            onProgress(progress);
          }
        },
      );

      // Extract the ZIP file
      await compute(_extractAudioFiles, (zipFilePath, preparing.path));
      final sortedFiles = await _getSortedAyahFiles(preparing);
      if (sortedFiles.isEmpty) {
        throw FormatException('No verse in the archive of surah $surahNumber');
      }
      if (replacing || archive != null) {
        _checkVerses(reciterId, surahNumber, preparing, sortedFiles);
      }

      // Pre-compute and cache ayah durations so the player shows them instantly.
      try {
        final paths = sortedFiles.map((f) => f.path).toList();
        final durations = await compute(parseMp3DurationsInIsolate, paths);
        await _writeDurationsCacheMs(preparing, sortedFiles, durations);
      } catch (e) {
        log('Failed to pre-compute durations at download: $e');
        // Not critical — warmUp will handle it later.
      }

      await _deleteDirectory(ready);
      preparing.renameSync(ready.path);
      if (_mustWait(reciterId, surahNumber, surahPath)) {
        _waiting[surahPath] = (reciterId, surahNumber);
      } else {
        await _putReadyFilesInPlace(surahPath);
      }

      // Update download status
      await _updateDownloadStatus(
        reciterId,
        surahNumber,
        true,
        version: archive?.surahs[surahNumber]?.version,
      );
    } catch (e) {
      _waiting.remove(surahPath);
      await _deleteDirectory(ready);
      // Update status to indicate failure, unless the former files are there.
      if (!replacing) {
        await _updateDownloadStatus(reciterId, surahNumber, false);
      }
      rethrow;
    } finally {
      // Clean up temporary files
      await _deleteDirectory(preparing);
      try {
        if (zipFile != null && zipFile.existsSync()) await zipFile.delete();
      } on FileSystemException catch (e) {
        log('Archive not deleted: $e');
      }
    }
  }

  /// Files that replace others must hold every verse, in their corrected
  /// version: they are the only ones left afterwards. So must those of a voice
  /// that is joined verse by verse to another one.
  void _checkVerses(
    String reciterId,
    int surahNumber,
    Directory directory,
    List<File> files,
  ) {
    final ayahs = {
      for (final file in files) _extractAyahNumberFromPath(file.path),
    };
    for (var ayah = 1; ayah <= quran.getVerseCount(surahNumber); ayah++) {
      if (!ayahs.contains(ayah)) {
        throw FormatException('Verse $surahNumber:$ayah is not in the archive');
      }
    }
    final correction = CorrectedAudioDataSource.correctionOf(
      reciterId,
      surahNumber,
    );
    if (correction != null &&
        CorrectedAudioDataSource.isOutdated(directory, correction)) {
      throw FormatException('The archive of surah $surahNumber is an old one');
    }
  }

  /// Whether verified files of this surah wait for the player to be done with
  /// the former ones.
  bool isReplacementReady(String reciterId, int surahNumber) =>
      _waiting.values.contains((reciterId, surahNumber));

  /// Puts in place the files that were waiting for the player.
  Future<void> applyReadyReplacements() async {
    for (final MapEntry(key: surahPath, value: (reciterId, surahNumber))
        in _waiting.entries.toList()) {
      if (_mustWait(reciterId, surahNumber, surahPath)) continue;
      if (_waiting.remove(surahPath) == null) continue;
      try {
        await _putReadyFilesInPlace(surahPath);
      } on FileSystemException catch (e) {
        // The former files are still there, and the message comes back.
        log('Audio of surah $surahNumber not replaced: $e');
        await _deleteDirectory(Directory('$surahPath$_readySuffix'));
      }
    }
  }

  bool _mustWait(String reciterId, int surahNumber, String surahPath) =>
      Directory(surahPath).existsSync() &&
      (_isInUse?.call(reciterId, surahNumber) ?? false);

  /// Nothing can run between the two renames, and [finishInterruptedReplacements]
  /// repairs an app killed there.
  Future<void> _putReadyFilesInPlace(String surahPath) async {
    final current = Directory(surahPath);
    final replaced = Directory('$surahPath$_replacedSuffix');
    if (current.existsSync()) {
      await _deleteDirectory(replaced);
      current.renameSync(replaced.path);
    }
    try {
      Directory('$surahPath$_readySuffix').renameSync(surahPath);
    } catch (_) {
      if (replaced.existsSync()) replaced.renameSync(surahPath);
      rethrow;
    }
    await _deleteDirectory(replaced);
  }

  /// Once per launch, before anything reads the files: ends the replacements
  /// that the last run left half done.
  Future<void> finishInterruptedReplacements() =>
      _interruptedFinished ??= _finishInterruptedReplacements();

  Future<void> _finishInterruptedReplacements() async {
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final audioDir = Directory(p.join(appDocDir.path, folderName));
      if (!audioDir.existsSync()) return;
      final folders = [
        for (final reciter in audioDir.listSync().whereType<Directory>())
          ...reciter.listSync().whereType<Directory>(),
      ];
      // The ready files first: with them, the former ones are not needed.
      for (final suffix in [_readySuffix, _replacedSuffix, _preparingSuffix]) {
        for (final folder in folders) {
          if (!folder.path.endsWith(suffix) || !folder.existsSync()) continue;
          final surahPath = folder.path.substring(
            0,
            folder.path.length - suffix.length,
          );
          try {
            if (suffix == _readySuffix) {
              await _putReadyFilesInPlace(surahPath);
            } else if (suffix == _replacedSuffix &&
                !Directory(surahPath).existsSync()) {
              folder.renameSync(surahPath);
            } else {
              await _deleteDirectory(folder);
            }
          } on FileSystemException catch (e) {
            log('Audio folder ${p.basename(folder.path)} left as it is: $e');
          }
        }
      }
    } catch (e) {
      log('Interrupted audio replacements not checked: $e');
    }
  }

  Future<void> _deleteDirectory(Directory directory) async {
    try {
      if (directory.existsSync()) await directory.delete(recursive: true);
    } on FileSystemException catch (e) {
      log('Audio folder ${p.basename(directory.path)} not deleted: $e');
    }
  }

  @override
  Future<bool> isSurahAudioDownloaded(String reciterId, int surahNumber) async {
    final status = await getSurahAudioStatus(reciterId, surahNumber);
    return status.isDownloaded;
  }

  @override
  Future<SurahAudioStatus> getSurahAudioStatus(
    String reciterId,
    int surahNumber,
  ) async {
    final statusMap = await _getDownloadStatusMap(reciterId);
    final key = surahNumber.toString();

    if (statusMap.containsKey(key)) {
      final data = statusMap[key] as Map<String, dynamic>;
      return SurahAudioStatus(
        surahNumber: surahNumber,
        reciterId: reciterId,
        isDownloaded: data['isDownloaded'] ?? false,
        localPath: data['localPath'],
        downloadedAt: data['downloadedAt'] != null
            ? DateTime.parse(data['downloadedAt'])
            : null,
      );
    }

    return SurahAudioStatus(surahNumber: surahNumber, reciterId: reciterId);
  }

  /// The version of the archive these files came from, null when it had none.
  Future<int?> receivedVersion(String reciterId, int surahNumber) async {
    final entry = (await _getDownloadStatusMap(reciterId))['$surahNumber'];
    return entry is Map ? entry['version'] as int? : null;
  }

  /// Whether a reciter other than Imam Sarr has this surah on the phone, and
  /// so may need its Wolof.
  Future<bool> hasOtherReciter(int surahNumber) async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final audioDir = Directory(p.join(appDocDir.path, folderName));
    if (!audioDir.existsSync()) return false;
    for (final folder in audioDir.listSync().whereType<Directory>()) {
      final id = p.basename(folder.path);
      if (id == imamSarrId || id == wolofArchiveId) continue;
      if (await isSurahAudioDownloaded(id, surahNumber)) return true;
    }
    return false;
  }

  @override
  Future<List<int>> getDownloadedSurahs(String reciterId) async {
    final statusMap = await _getDownloadStatusMap(reciterId);
    final downloadedSurahs = <int>[];

    for (final entry in statusMap.entries) {
      final data = entry.value as Map<String, dynamic>;
      if (data['isDownloaded'] == true) {
        final surahNumber = int.tryParse(entry.key);
        if (surahNumber != null) {
          downloadedSurahs.add(surahNumber);
        }
      }
    }

    downloadedSurahs.sort();
    return downloadedSurahs;
  }

  @override
  Future<List<AyahAudio>> getAyahAudios(
    String reciterId,
    int surahNumber,
  ) async {
    await finishInterruptedReplacements();
    final surahPath = await getSurahAudioPath(reciterId, surahNumber);
    final surahDir = Directory(surahPath);

    if (!surahDir.existsSync()) {
      return [];
    }

    final files = await _getSortedAyahFiles(surahDir);
    final durationsMs = await _readDurationsCacheMs(surahDir, files);
    final audioFiles = <AyahAudio>[];

    for (var index = 0; index < files.length; index++) {
      final file = files[index];
      final ayahNumber = _extractAyahNumberFromPath(file.path);
      if (ayahNumber == null) {
        continue;
      }
      final durationMs = durationsMs != null && index < durationsMs.length
          ? durationsMs[index]
          : null;
      final duration = durationMs != null
          ? Duration(milliseconds: durationMs)
          : null;
      audioFiles.add(
        AyahAudio(
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
          reciterId: reciterId,
          localPath: file.path,
          duration: duration,
        ),
      );
    }

    return audioFiles;
  }

  @override
  Future<void> warmUpAyahDurations(String reciterId, int surahNumber) async {
    final completer = Completer<void>();
    _warmupChain = _warmupChain.catchError((_) {}).then((_) async {
      try {
        await _performWarmUpAyahDurations(reciterId, surahNumber);
        if (!completer.isCompleted) {
          completer.complete();
        }
      } catch (e, st) {
        if (!completer.isCompleted) {
          completer.completeError(e, st);
        }
      }
    });
    return completer.future;
  }

  @override
  Future<void> deleteSurahAudio(String reciterId, int surahNumber) async {
    final surahPath = await getSurahAudioPath(reciterId, surahNumber);
    final surahDir = Directory(surahPath);

    _waiting.remove(surahPath);
    for (final suffix in [_preparingSuffix, _readySuffix, _replacedSuffix]) {
      await _deleteDirectory(Directory('$surahPath$suffix'));
    }
    if (surahDir.existsSync()) {
      await surahDir.delete(recursive: true);
    }

    // Update download status
    await _updateDownloadStatus(reciterId, surahNumber, false);
  }

  @override
  Future<String> getSurahAudioPath(String reciterId, int surahNumber) async {
    final reciterDir = await _getReciterDirectory(reciterId);
    final surahString = surahNumber.toString().padLeft(3, '0');
    return p.join(reciterDir.path, surahString);
  }

  /// Get the directory for a specific reciter
  Future<Directory> _getReciterDirectory(String reciterId) async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final audioDir = Directory(p.join(appDocDir.path, folderName, reciterId));

    if (!audioDir.existsSync()) {
      audioDir.createSync(recursive: true);
    }

    return audioDir;
  }

  static void _extractAudioFiles((String, String) paths) {
    final (zipPath, outputPath) = paths;
    final input = InputFileStream(zipPath);
    try {
      final archive = ZipDecoder().decodeStream(input);
      for (final entry in archive) {
        if (!entry.isFile || !_isAudioFile(entry.name)) continue;
        final data = entry.content;
        if (data.length >= 1024 && _hasValidAudioHeader(data)) {
          File(
            p.join(outputPath, p.basename(entry.name)),
          ).writeAsBytesSync(data, flush: true);
        }
        entry.clear();
      }
    } finally {
      input.closeSync();
    }
  }

  /// Check if a file is an audio file based on its extension
  static bool _isAudioFile(String filename) {
    final extension = p.extension(filename).toLowerCase();
    return ['.mp3', '.wav', '.m4a', '.aac', '.ogg'].contains(extension);
  }

  /// Check if data has a valid audio file header
  static bool _hasValidAudioHeader(List<int> data) {
    if (data.length < 4) return false;

    // Check for MP3 header (ID3 tag or MPEG frame sync)
    // ID3v2 starts with "ID3"
    if (data[0] == 0x49 && data[1] == 0x44 && data[2] == 0x33) {
      return true;
    }
    // MPEG frame sync: starts with 0xFF 0xFB, 0xFF 0xFA, or 0xFF 0xF3
    if (data[0] == 0xFF &&
        (data[1] == 0xFB ||
            data[1] == 0xFA ||
            data[1] == 0xF3 ||
            data[1] == 0xF2)) {
      return true;
    }

    // Check for WAV header (RIFF....WAVE)
    if (data.length >= 12 &&
        data[0] == 0x52 &&
        data[1] == 0x49 &&
        data[2] == 0x46 &&
        data[3] == 0x46 &&
        data[8] == 0x57 &&
        data[9] == 0x41 &&
        data[10] == 0x56 &&
        data[11] == 0x45) {
      return true;
    }

    // Check for OGG header (OggS)
    if (data[0] == 0x4F &&
        data[1] == 0x67 &&
        data[2] == 0x67 &&
        data[3] == 0x53) {
      return true;
    }

    // Check for M4A/AAC (ftyp or free/mdat box)
    if (data.length >= 8 &&
        data[4] == 0x66 &&
        data[5] == 0x74 &&
        data[6] == 0x79 &&
        data[7] == 0x70) {
      return true;
    }

    return false;
  }

  /// Get the download status map for a reciter
  Future<Map<String, dynamic>> _getDownloadStatusMap(String reciterId) async {
    final reciterDir = await _getReciterDirectory(reciterId);
    final statusFile = File(p.join(reciterDir.path, _statusFileName));

    if (!statusFile.existsSync()) {
      return {};
    }

    try {
      final content = await statusFile.readAsString();
      return json.decode(content) as Map<String, dynamic>;
    } catch (e) {
      return {};
    }
  }

  /// Update the download status for a surah
  Future<void> _updateDownloadStatus(
    String reciterId,
    int surahNumber,
    bool isDownloaded, {
    int? version,
  }) async {
    final statusMap = await _getDownloadStatusMap(reciterId);
    final key = surahNumber.toString();

    if (isDownloaded) {
      final surahPath = await getSurahAudioPath(reciterId, surahNumber);
      statusMap[key] = {
        'isDownloaded': true,
        'localPath': surahPath,
        'downloadedAt': DateTime.now().toIso8601String(),
        'version': ?version,
      };
    } else {
      statusMap.remove(key);
    }

    final reciterDir = await _getReciterDirectory(reciterId);
    final statusFile = File(p.join(reciterDir.path, _statusFileName));
    await statusFile.writeAsString(json.encode(statusMap));
  }

  Future<void> _performWarmUpAyahDurations(
    String reciterId,
    int surahNumber,
  ) async {
    final surahPath = await getSurahAudioPath(reciterId, surahNumber);
    final surahDir = Directory(surahPath);
    if (!surahDir.existsSync()) {
      return;
    }

    final files = await _getSortedAyahFiles(surahDir);
    if (files.isEmpty) {
      return;
    }

    final cachedDurations = await _readDurationsCacheMs(surahDir, files);
    final durationsMs =
        cachedDurations != null && cachedDurations.length == files.length
        ? List<int?>.from(cachedDurations)
        : List<int?>.filled(files.length, null);

    if (durationsMs.every((duration) => duration != null && duration > 0)) {
      return;
    }

    final sizes = [for (final file in files) file.lengthSync()];

    // Collect files that still need duration probing.
    final uncachedIndices = <int>[];
    final uncachedPaths = <String>[];
    for (var i = 0; i < files.length; i++) {
      if (durationsMs[i] == null || durationsMs[i]! <= 0) {
        uncachedIndices.add(i);
        uncachedPaths.add(files[i].path);
      }
    }

    // Fast path: parse MP3 headers in a background isolate.
    final sw = Stopwatch()..start();
    try {
      final parsed = await Isolate.run(
        () => parseMp3DurationsInIsolate(uncachedPaths),
      );
      final successCount = parsed.where((d) => d != null && d > 0).length;
      log(
        'MP3 header parsing: $successCount/${uncachedPaths.length} files '
        'parsed in ${sw.elapsedMilliseconds}ms',
      );
      for (var j = 0; j < uncachedIndices.length; j++) {
        if (parsed[j] != null && parsed[j]! > 0) {
          durationsMs[uncachedIndices[j]] = parsed[j];
        }
      }
    } catch (e) {
      log(
        'MP3 header parsing failed in ${sw.elapsedMilliseconds}ms, '
        'falling back to ffprobe: $e',
      );
    }

    for (final index in uncachedIndices) {
      if ((durationsMs[index] ?? 0) > 0) continue;
      final duration = await VerseVideoBuilder.probeDuration(files[index].path);
      durationsMs[index] = duration?.inMilliseconds;
    }

    // The files were replaced meanwhile: the new ones, under the same names,
    // came with their own durations.
    for (var i = 0; i < files.length; i++) {
      if (!files[i].existsSync() || files[i].lengthSync() != sizes[i]) return;
    }
    await _writeDurationsCacheMs(surahDir, files, durationsMs);
  }

  Future<List<File>> _getSortedAyahFiles(Directory surahDir) async {
    final entries = <MapEntry<int, File>>[];
    final files = surahDir.listSync().whereType<File>();

    for (final file in files) {
      if (!_isAudioFile(file.path)) {
        continue;
      }
      if (!await file.exists() || await file.length() <= 0) {
        continue;
      }
      final ayahNumber = _extractAyahNumberFromPath(file.path);
      if (ayahNumber != null) {
        entries.add(MapEntry(ayahNumber, file));
      }
    }

    entries.sort((a, b) => a.key.compareTo(b.key));
    return entries.map((entry) => entry.value).toList();
  }

  int? _extractAyahNumberFromPath(String path) {
    final filename = p.basenameWithoutExtension(path);
    final parts = filename.split('-');
    if (parts.length != 2) {
      return null;
    }
    return int.tryParse(parts[1]);
  }

  Future<List<int?>?> _readDurationsCacheMs(
    Directory surahDir,
    List<File> sortedAudioFiles,
  ) async {
    final cacheFile = File(p.join(surahDir.path, _durationCacheFileName));
    if (!cacheFile.existsSync()) {
      return null;
    }

    try {
      final raw = await cacheFile.readAsString();
      final payload = json.decode(raw) as Map<String, dynamic>;

      final schemaVersion = payload['schemaVersion'];
      if (schemaVersion != _durationCacheSchemaVersion) {
        return null;
      }

      final trackFiles = payload['trackFiles'];
      final durationsMsRaw = payload['durationsMs'];
      if (trackFiles is! List || durationsMsRaw is! List) {
        return null;
      }
      if (trackFiles.length != sortedAudioFiles.length ||
          durationsMsRaw.length != sortedAudioFiles.length) {
        return null;
      }

      for (var i = 0; i < sortedAudioFiles.length; i++) {
        final expected = p.basename(sortedAudioFiles[i].path);
        if (trackFiles[i] != expected) {
          return null;
        }
      }

      return durationsMsRaw.map<int?>((value) {
        if (value is int && value > 0) {
          return value;
        }
        if (value is num && value > 0) {
          return value.toInt();
        }
        return null;
      }).toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeDurationsCacheMs(
    Directory surahDir,
    List<File> sortedAudioFiles,
    List<int?> durationsMs,
  ) async {
    if (sortedAudioFiles.length != durationsMs.length) {
      return;
    }
    final totalMs = durationsMs.any((item) => item == null)
        ? null
        : durationsMs.fold<int>(0, (sum, value) => sum + value!);
    final payload = <String, dynamic>{
      'schemaVersion': _durationCacheSchemaVersion,
      'generatedAt': DateTime.now().toIso8601String(),
      'trackFiles': sortedAudioFiles
          .map((file) => p.basename(file.path))
          .toList(),
      'durationsMs': durationsMs,
      'totalMs': totalMs,
    };

    final cacheFile = File(p.join(surahDir.path, _durationCacheFileName));
    await cacheFile.writeAsString(json.encode(payload), flush: true);
  }
}
