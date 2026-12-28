import '../../domain/entities/audio_mode.dart';
import '../../domain/repositories/download_repository.dart';
import '../models/downloaded_surah.dart';

/// The downloads as a person sees them: a surah of a reciter heard with the
/// Wolof is there once both archives are.
///
/// The download queue, which handles each archive for itself, uses the
/// repository behind this one.
class HeardSurahsRepository implements DownloadRepository {
  final DownloadRepository _archives;
  final Future<AudioMode> Function(String reciterId) _modeOf;

  /// Whether the Wolof of a surah was downloaded by itself, and not only for
  /// another reciter: then only is it a download of Imam Sarr.
  final Future<bool> Function(int surahNumber)? _isWolofKeptAlone;

  HeardSurahsRepository(
    this._archives,
    this._modeOf, {
    Future<bool> Function(int surahNumber)? isWolofKeptAlone,
  }) : _isWolofKeptAlone = isWolofKeptAlone;

  Future<bool> _isOwn(String reciterId, int surahNumber) async =>
      reciterId != wolofArchiveId ||
      (await _isWolofKeptAlone?.call(surahNumber) ?? true);

  Future<bool> _needsWolof(String reciterId) async =>
      needsWolofArchive(reciterId, await _modeOf(reciterId));

  @override
  Future<bool> isSurahDownloaded(String reciterId, int surahNumber) async =>
      await _archives.isSurahDownloaded(reciterId, surahNumber) &&
      await _isOwn(reciterId, surahNumber) &&
      (!await _needsWolof(reciterId) ||
          await _archives.isSurahDownloaded(
            wolofArchiveFor(reciterId),
            surahNumber,
          ));

  @override
  Future<List<DownloadedSurah>> getDownloadedSurahs(String reciterId) async {
    final surahs = await _archives.getDownloadedSurahs(reciterId);
    if (reciterId == wolofArchiveId) {
      return [
        for (final surah in surahs)
          if (await _isOwn(reciterId, surah.surahNumber)) surah,
      ];
    }
    if (surahs.isEmpty || !await _needsWolof(reciterId)) return surahs;
    final wolof = {
      for (final surah in await _archives.getDownloadedSurahs(
        wolofArchiveFor(reciterId),
      ))
        if (surah.isComplete) surah.surahNumber,
    };
    return [
      for (final surah in surahs)
        wolof.contains(surah.surahNumber) ? surah : surah.withoutWolof(),
    ];
  }

  @override
  Future<DownloadedSurah?> getDownloadedSurah(
    String reciterId,
    int surahNumber,
  ) async {
    final surah = await _archives.getDownloadedSurah(reciterId, surahNumber);
    if (surah == null || !await _isOwn(reciterId, surahNumber)) return null;
    if (!await _needsWolof(reciterId)) return surah;
    return await _archives.isSurahDownloaded(
          wolofArchiveFor(reciterId),
          surahNumber,
        )
        ? surah
        : surah.withoutWolof();
  }

  @override
  bool tryStartSurahDownload(String reciterId, int surahNumber) =>
      _archives.tryStartSurahDownload(reciterId, surahNumber);

  @override
  void finishSurahDownload(String reciterId, int surahNumber) =>
      _archives.finishSurahDownload(reciterId, surahNumber);

  @override
  bool isSurahDownloadInProgress(String reciterId, int surahNumber) =>
      _archives.isSurahDownloadInProgress(reciterId, surahNumber);

  @override
  Future<void> markSurahAsDownloaded(
    String reciterId,
    int surahNumber,
    String filePath,
  ) => _archives.markSurahAsDownloaded(reciterId, surahNumber, filePath);

  @override
  Future<void> markSurahAsInProgress(
    String reciterId,
    int surahNumber,
    String filePath,
  ) => _archives.markSurahAsInProgress(reciterId, surahNumber, filePath);

  @override
  Future<void> removeSurahDownload(String reciterId, int surahNumber) =>
      _archives.removeSurahDownload(reciterId, surahNumber);

  @override
  Future<Map<String, int>> getDownloadStats(String reciterId) =>
      _archives.getDownloadStats(reciterId);
}
