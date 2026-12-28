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
import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/surah_audio_status.dart';
import '../../domain/entities/ayah_audio.dart';
import '../datasources/audio_data_source.dart';
import '../models/recitation_answer.dart';
import 'audio_catalog_data_source.dart';
import 'corrected_audio_data_source.dart';
import 'surah_files_store.dart';
import 'verse_archive_data_source.dart';
import 'verse_fetcher.dart' show ArchiveAddress;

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

  /// What each folder holds, and what it should.
  late final SurahFilesStore files = SurahFilesStore(
    getSurahAudioPath,
    now: _now,
  );
  final DateTime Function() _now;

  /// Downloads only the verses that are missing. Returns false when the app
  /// may not: the whole archive is then downloaded.
  final Future<bool> Function(
    String archiveId,
    int surahNumber, {
    void Function(double progress)? onProgress,
  })?
  _fetchMissing;

  /// Before the files of a surah are replaced or deleted.
  final void Function(String archiveId, int surahNumber)? _onReplacing;

  /// Whether a surah that lacks a verse is read as if nothing was there.
  final bool Function()? _isWholeRequired;

  /// Whether the voices besides Imam Sarr are no longer offered.
  final bool Function()? _areVoicesClosed;

  /// Whether his Wolof can be listened to by itself, like a reciter.
  final Future<bool> Function()? _isWolofOffered;

  /// What our server says of a voice of Quran Foundation.
  final RecitationState? Function(String reciterId)? _recitationState;

  /// Surahs whose Wolof was asked for by itself, not for a reciter.
  final Set<int> _wolofAskedAlone = {};

  AudioLocalDataSource(
    this._dio, {
    AudioCatalogDataSource? catalog,
    bool Function(String reciterId, int surahNumber)? isInUse,
    Future<bool> Function(
      String archiveId,
      int surahNumber, {
      void Function(double progress)? onProgress,
    })?
    fetchMissing,
    void Function(String archiveId, int surahNumber)? onReplacing,
    bool Function()? isWholeRequired,
    bool Function()? areVoicesClosed,
    Future<bool> Function()? isWolofOffered,
    RecitationState? Function(String reciterId)? recitationState,
    DateTime Function() now = DateTime.now,
  }) : _catalog = catalog,
       _now = now,
       _recitationState = recitationState,
       _isInUse = isInUse,
       _fetchMissing = fetchMissing,
       _onReplacing = onReplacing,
       _isWholeRequired = isWholeRequired,
       _areVoicesClosed = areVoicesClosed,
       _isWolofOffered = isWolofOffered;

  /// Whether nothing more of this voice may be downloaded.
  bool isClosed(String archiveId) =>
      archiveId != imamSarrId &&
      !isWolofArchive(archiveId) &&
      (_areVoicesClosed?.call() ?? false);

  /// Where a surah is online, null when it is not, or not for us any more.
  Future<ArchiveAddress?> addressOf(String archiveId, int surahNumber) async {
    if (archiveId == imamSarrId || _catalog == null) {
      final name = surahNumber.toString().padLeft(3, '0');
      return (
        url: '$_baseUrl/$archiveId/$name.zip',
        bytes: null,
        version: null,
        verseUrl: null,
        verses: null,
      );
    }
    return isClosed(archiveId)
        ? null
        : _addressInCatalog(archiveId, surahNumber);
  }

  /// The same, even for a voice that is no longer offered: what is on the
  /// phone still follows the corrections of its source.
  Future<ArchiveAddress?> _addressInCatalog(
    String archiveId,
    int surahNumber,
  ) async {
    final archive = (await _catalog?.load())?.byId(archiveId);
    final surah = archive?.surahs[surahNumber];
    if (archive == null || surah == null) return null;
    if (archive.isFoundation) {
      final verses = foundationVerses(
        surahNumber,
        verseUrl: archive.verseUrl!,
        state: _recitationState?.call(archiveId),
      );
      return (
        url: verses.values.firstOrNull ?? '',
        bytes: surah.bytes,
        version: surah.version,
        verseUrl: null,
        verses: verses,
      );
    }
    return (
      url: archive.urlOf(surahNumber),
      bytes: surah.bytes,
      version: surah.version,
      verseUrl: archive.verseUrl,
      verses: null,
    );
  }

  /// Deletes the verses of a surah of Quran Foundation that are no longer
  /// theirs: taken away, or at another address. Returns whether some were.
  Future<bool> followSource(String archiveId, int surahNumber) async {
    final changed = await _changedSource(archiveId, surahNumber);
    if (changed == null) return false;
    final followed = await files.begin(
      archiveId,
      surahNumber,
      changed.index,
      version: changed.version,
    );
    return followed.verses.length < changed.manifest.verses.length;
  }

  /// Whether [followSource] has something to do.
  Future<bool> isSourceChanged(String archiveId, int surahNumber) async =>
      await _changedSource(archiveId, surahNumber) != null;

  Future<({SurahManifest manifest, ArchiveIndex index, int? version})?>
  _changedSource(String archiveId, int surahNumber) async {
    final manifest = await files.read(archiveId, surahNumber);
    if (manifest == null) return null;
    final address = await _addressInCatalog(archiveId, surahNumber);
    final verses = address?.verses;
    if (address == null || verses == null) return null;
    final index = VerseArchiveDataSource.ofAddresses(
      verses,
      surahNumber,
      surahBytes: address.bytes,
    );
    if (manifest.archive == index.fingerprint &&
        manifest.version == address.version) {
      return null;
    }
    return (manifest: manifest, index: index, version: address.version);
  }

  /// A surah of Quran Foundation whose files had to go: it no longer counts as
  /// downloaded, whatever is left of it.
  Future<void> forgetDownload(String archiveId, int surahNumber) =>
      _updateDownloadStatus(archiveId, surahNumber, false);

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
    // The verses of Quran Foundation are replaced one by one.
    if ((!replacing || isFoundationVoice(reciterId)) &&
        await _keepWhatCameByItself(reciterId, surahNumber, onProgress)) {
      return;
    }
    final surahPath = await getSurahAudioPath(reciterId, surahNumber);
    final preparing = Directory('$surahPath$_preparingSuffix');
    final ready = Directory('$surahPath$_readySuffix');
    File? zipFile;

    try {
      // Create URL for the ZIP file
      final surahString = surahNumber.toString().padLeft(3, '0');
      final address = await addressOf(reciterId, surahNumber);
      if (address == null) {
        throw StateError('Surah $surahNumber of $reciterId is not online');
      }

      await _deleteDirectory(preparing);
      preparing.createSync(recursive: true);

      if (address.verseUrl != null) {
        await _downloadVerses(address, surahNumber, preparing, onProgress);
      } else {
        // Download the ZIP file
        final tempDir = await getTemporaryDirectory();
        final zipFilePath = p.join(
          tempDir.path,
          '${reciterId}_$surahString.zip',
        );
        zipFile = File(zipFilePath);

        await _dio.download(
          address.url,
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
      }
      await SurahFilesStore.describe(
        preparing.path,
        surahNumber,
        source: address.url,
        version: address.version,
        keepFor: {
          ...?(await files.read(reciterId, surahNumber))?.keepFor,
          ...await keepersOf(reciterId, surahNumber),
        },
      );
      final sortedFiles = await _getSortedAyahFiles(preparing);
      if (sortedFiles.isEmpty) {
        throw FormatException('No verse in the archive of surah $surahNumber');
      }
      if (replacing || address.version != null) {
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
        await _replace(reciterId, surahNumber);
      }

      // Update download status
      await _updateDownloadStatus(
        reciterId,
        surahNumber,
        true,
        version: address.version,
      );
      await _keepWolofFor(reciterId, surahNumber);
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

  /// The verses of a surah whose files are apart, in [folder].
  Future<void> _downloadVerses(
    ArchiveAddress address,
    int surahNumber,
    Directory folder,
    void Function(double progress)? onProgress,
  ) async {
    final source = VerseArchiveDataSource(_dio);
    final list = await source.openList(
      address.url,
      address.verseUrl!,
      surahNumber,
    );
    var received = 0;
    final waiting = list.verses.values.iterator;
    Future<void> work() async {
      while (waiting.moveNext()) {
        final verse = waiting.current;
        await for (final (_, bytes) in source.read(list, [verse])) {
          final name = SurahFilesStore.fileName(surahNumber, verse.ayah);
          await File(p.join(folder.path, name)).writeAsBytes(bytes);
          onProgress?.call((received += bytes.length) / list.totalBytes);
        }
      }
    }

    // Three at a time, as when they are listened to.
    await Future.wait([work(), work(), work()], eagerError: false);
  }

  /// « Télécharger », for a surah that the app may have begun to fetch by
  /// itself: only what is missing is downloaded, and no file moves. Returns
  /// false when the whole archive must be downloaded.
  Future<bool> _keepWhatCameByItself(
    String reciterId,
    int surahNumber,
    void Function(double progress)? onProgress,
  ) async {
    final isFetched =
        await _fetchMissing?.call(
          reciterId,
          surahNumber,
          onProgress: onProgress,
        ) ??
        false;
    var manifest = await files.read(reciterId, surahNumber);
    if (!(manifest?.isComplete ?? false)) {
      if (!isFetched) return false;
      throw FileSystemException('Surah $surahNumber is not complete');
    }
    final keepers = await keepersOf(reciterId, surahNumber);
    manifest = await files.updateKeepFor(
      reciterId,
      surahNumber,
      (former) => {...former, ...keepers},
    );
    await _updateDownloadStatus(
      reciterId,
      surahNumber,
      true,
      version: manifest?.version,
    );
    await _keepWolofFor(reciterId, surahNumber);
    return true;
  }

  /// For whom the person keeps a surah. The Wolof is shared by the reciters
  /// whose recitation is downloaded.
  Future<Set<String>> keepersOf(String archiveId, int surahNumber) async {
    if (!isWolofArchive(archiveId)) return {archiveId};
    final reciters = {
      for (final id in await _recitersWith(archiveId))
        if (await isSurahAudioDownloaded(id, surahNumber)) id,
    };
    return {
      ...reciters,
      if (reciters.isEmpty ||
          archiveId == wolofArchiveId && _wolofAskedAlone.contains(surahNumber))
        archiveId,
    };
  }

  /// The Wolof of a surah is asked for by itself: it no longer goes with the
  /// last reciter who needs it.
  Future<void> keepWolofAlone(int surahNumber) async {
    _wolofAskedAlone.add(surahNumber);
    await files.updateKeepFor(
      wolofArchiveId,
      surahNumber,
      (former) => former.isEmpty ? former : {...former, wolofArchiveId},
    );
  }

  /// Whether the Wolof of a downloaded surah was asked for by itself.
  Future<bool> isWolofKeptAlone(int surahNumber) async {
    final manifest = await files.read(wolofArchiveId, surahNumber);
    return manifest == null || manifest.keepFor.contains(wolofArchiveId);
  }

  /// The Wolof already there is now kept for this reciter too.
  Future<void> _keepWolofFor(String reciterId, int surahNumber) async {
    final wolof = wolofArchiveFor(reciterId);
    if (reciterId == imamSarrId ||
        isWolofArchive(reciterId) ||
        !await isSurahAudioDownloaded(wolof, surahNumber)) {
      return;
    }
    await files.updateKeepFor(
      wolof,
      surahNumber,
      (former) => {...former, reciterId},
    );
  }

  /// This reciter does not need the Wolof of a surah any more. Returns whether
  /// it no longer counts as downloaded: it goes with the last reciter who has
  /// something of this surah, even fetched by the app itself, unless it was
  /// asked for by itself. [wolofArchiveId] gives that up.
  ///
  /// With [keepsFiles], it stays, as something the app fetched by itself.
  Future<bool> releaseWolof(
    String reciterId,
    int surahNumber, {
    bool keepsFiles = false,
  }) async {
    final wolof = isWolofArchive(reciterId)
        ? reciterId
        : wolofArchiveFor(reciterId);
    var isDownloadedForOther = false;
    var isUsed = keepsFiles;
    for (final id in await _recitersWith(wolof)) {
      if (id == reciterId) continue;
      if (await isSurahAudioDownloaded(id, surahNumber)) {
        isDownloadedForOther = true;
      }
      if ((await versesThere(id, surahNumber)).isNotEmpty) isUsed = true;
    }
    if (reciterId == wolofArchiveId) _wolofAskedAlone.remove(surahNumber);
    final isOffered =
        wolof == wolofArchiveId && (await _isWolofOffered?.call() ?? false);
    final kept = await files.updateKeepFor(wolof, surahNumber, (former) {
      final others = {...former}..remove(reciterId);
      if (!isDownloadedForOther && !isOffered) others.remove(wolof);
      return others;
    });
    if (isDownloadedForOther || (kept?.keepFor.contains(wolof) ?? false)) {
      return false;
    }
    if (isUsed) {
      await _updateDownloadStatus(wolof, surahNumber, false);
    } else {
      await deleteSurahAudio(wolof, surahNumber);
    }
    return true;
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
        await _replace(reciterId, surahNumber);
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

  Future<void> _replace(String reciterId, int surahNumber) {
    _onReplacing?.call(reciterId, surahNumber);
    return files.replacing(reciterId, surahNumber, _putReadyFilesInPlace);
  }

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
    final manifest = await files.read(reciterId, surahNumber);
    if (manifest != null) return manifest.version;
    final entry = (await _getDownloadStatusMap(reciterId))['$surahNumber'];
    return entry is Map ? entry['version'] as int? : null;
  }

  /// The reciters other than Imam Sarr who have a folder, and are heard with
  /// this Wolof.
  Future<List<String>> _recitersWith(String wolof) async => [
    for (final id in await archivesHere())
      if (id != imamSarrId &&
          !isWolofArchive(id) &&
          wolofArchiveFor(id) == wolof)
        id,
  ];

  /// The archives that have a folder on the phone.
  Future<List<String>> archivesHere() async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final audioDir = Directory(p.join(appDocDir.path, folderName));
    if (!audioDir.existsSync()) return const [];
    return [
      for (final folder in audioDir.listSync().whereType<Directory>())
        p.basename(folder.path),
    ];
  }

  /// The surahs that have a folder, whole or not.
  Future<List<int>> surahFolders(String archiveId) async {
    final directory = await _getReciterDirectory(archiveId);
    return [
      for (final folder in directory.listSync().whereType<Directory>())
        ?int.tryParse(p.basename(folder.path)),
    ]..sort();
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
    final manifest = await files.read(reciterId, surahNumber);
    if (manifest != null && !manifest.isComplete) return [];
    final audios = await versesThere(reciterId, surahNumber);
    if (manifest == null && (_isWholeRequired?.call() ?? false)) {
      final verses = {for (final audio in audios) audio.ayahNumber};
      for (var ayah = 1; ayah <= quran.getVerseCount(surahNumber); ayah++) {
        if (!verses.contains(ayah)) return [];
      }
    }
    return audios;
  }

  /// The verses that can be played now, even when others are missing.
  Future<List<AyahAudio>> versesThere(String reciterId, int surahNumber) async {
    await finishInterruptedReplacements();
    final surahPath = await getSurahAudioPath(reciterId, surahNumber);
    final surahDir = Directory(surahPath);

    if (!surahDir.existsSync()) {
      return [];
    }

    final manifest = await files.read(reciterId, surahNumber);
    if (manifest != null &&
        manifest.verses.values.every((verse) => verse.milliseconds != null)) {
      return [
        for (final ayah in manifest.verses.keys.toList()..sort())
          AyahAudio(
            surahNumber: surahNumber,
            ayahNumber: ayah,
            reciterId: reciterId,
            localPath: p.join(
              surahPath,
              SurahFilesStore.fileName(surahNumber, ayah),
            ),
            duration: Duration(
              milliseconds: manifest.verses[ayah]!.milliseconds!,
            ),
          ),
      ];
    }

    final audioPaths = [
      for (final file in await _getSortedAyahFiles(surahDir))
        // A file without its line belongs to another version.
        if (manifest?.verses.containsKey(
              _extractAyahNumberFromPath(file.path),
            ) ??
            true)
          file,
    ];
    final durationsMs = await _readDurationsCacheMs(surahDir, audioPaths);
    final audioFiles = <AyahAudio>[];

    for (var index = 0; index < audioPaths.length; index++) {
      final file = audioPaths[index];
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
    _onReplacing?.call(reciterId, surahNumber);
    await files.replacing(reciterId, surahNumber, (_) async {
      for (final suffix in [_preparingSuffix, _readySuffix, _replacedSuffix]) {
        await _deleteDirectory(Directory('$surahPath$suffix'));
      }
      if (surahDir.existsSync()) await surahDir.delete(recursive: true);
    });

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

    final known = await versesThere(reciterId, surahNumber);
    if (known.every((audio) => (audio.duration?.inMilliseconds ?? 0) > 0)) {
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
