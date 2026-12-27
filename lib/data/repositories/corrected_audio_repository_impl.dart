import 'dart:developer';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/corrected_surah_audio.dart';
import '../../domain/repositories/corrected_audio_repository.dart';
import '../../domain/repositories/download_repository.dart';
import '../datasources/audio_catalog_data_source.dart';
import '../datasources/audio_local_data_source.dart';
import '../datasources/corrected_audio_data_source.dart';

class CorrectedAudioRepositoryImpl implements CorrectedAudioRepository {
  final DownloadRepository _downloads;
  final AudioLocalDataSource _audio;

  /// The versions online of the voices besides the recordings of Imam Sarr.
  final AudioCatalogDataSource? _catalog;

  /// What a surah of a reciter needs, in the way he is heard now.
  final Future<List<String>> Function(String reciterId)? _archivesOf;

  /// Whether nothing more of a voice may be downloaded.
  final bool Function(String archiveId)? _isClosed;

  CorrectedAudioRepositoryImpl(
    this._downloads,
    this._audio, {
    AudioCatalogDataSource? catalog,
    Future<List<String>> Function(String reciterId)? archivesOf,
    bool Function(String archiveId)? isClosed,
  }) : _isClosed = isClosed,
       _catalog = catalog,
       _archivesOf = archivesOf;

  static String _dismissedKey(String reciterId) =>
      'corrected_audio_dismissed_$reciterId';

  @override
  Future<List<CorrectedSurahAudio>> outdatedSurahs(String reciterId) async {
    final corrections = CorrectedAudioDataSource.corrections[reciterId];
    if (corrections == null) return _newerSurahs(reciterId);

    final downloaded = {
      for (final surah in await _downloads.getDownloadedSurahs(reciterId))
        if (surah.isComplete) surah.surahNumber,
    };
    final outdated = <CorrectedSurahAudio>[];
    for (final correction in corrections) {
      final surah = correction.surahNumber;
      if (!downloaded.contains(surah)) continue;
      // The corrected files are there, and wait for the player.
      if (_audio.isReplacementReady(reciterId, surah)) continue;
      try {
        final directory = Directory(
          await _audio.getSurahAudioPath(reciterId, surah),
        );
        if (CorrectedAudioDataSource.isOutdated(directory, correction)) {
          outdated.add(correction);
        }
      } on FileSystemException catch (e) {
        log('Corrected audio: surah $surah not checked: $e');
      }
    }
    return outdated;
  }

  /// The archives of the catalogue tell their version.
  Future<List<CorrectedSurahAudio>> _newerSurahs(String reciterId) async {
    final catalog = await _catalog?.load();
    if (catalog == null) return const [];
    final surahs = <int, CorrectedSurahAudio>{};
    for (final id in await _archivesOf?.call(reciterId) ?? [reciterId]) {
      if (_isClosed?.call(id) ?? false) continue;
      final online = catalog.byId(id)?.surahs ?? const {};
      for (final surah in await _downloads.getDownloadedSurahs(id)) {
        final latest = online[surah.surahNumber];
        if (!surah.isComplete || latest == null) continue;
        final received = await _audio.receivedVersion(id, surah.surahNumber);
        if (received == null || received >= latest.version) continue;
        final other = surahs[surah.surahNumber];
        surahs[surah.surahNumber] = CorrectedSurahAudio(
          surahNumber: surah.surahNumber,
          megabytes: (other?.megabytes ?? 0) + (latest.bytes / 1e6).ceil(),
          versions: {...?other?.versions, id: latest.version},
        );
      }
    }
    return [for (final surah in surahs.keys.toList()..sort()) surahs[surah]!];
  }

  /// `67`, or `67:wolof-imamsarr:2`: closing the message about one version says
  /// nothing about the next one.
  static List<String> _marksOf(CorrectedSurahAudio correction) => [
    if (correction.versions.isEmpty) '${correction.surahNumber}',
    for (final MapEntry(:key, :value) in correction.versions.entries)
      '${correction.surahNumber}:$key:$value',
  ];

  Future<List<String>> _marks(String reciterId) async =>
      (await SharedPreferences.getInstance()).getStringList(
        _dismissedKey(reciterId),
      ) ??
      const [];

  @override
  Future<Set<int>> dismissedSurahs(
    String reciterId,
    List<CorrectedSurahAudio> outdated,
  ) async {
    final marks = {...await _marks(reciterId)};
    return {
      for (final correction in outdated)
        if (_marksOf(correction).every(marks.contains)) correction.surahNumber,
    };
  }

  @override
  Future<void> dismiss(
    String reciterId,
    Iterable<CorrectedSurahAudio> corrections,
  ) async {
    final marks = {
      ...await _marks(reciterId),
      for (final correction in corrections) ..._marksOf(correction),
    };
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_dismissedKey(reciterId), marks.toList());
  }
}
