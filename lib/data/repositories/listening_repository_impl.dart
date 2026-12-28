import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/verse_completion.dart';
import '../../domain/entities/arriving_audio.dart';
import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/ayah_audio.dart';
import '../../domain/repositories/listening_repository.dart';
import '../datasources/audio_cache_keeper.dart';
import '../datasources/audio_local_data_source.dart';
import '../datasources/surah_files_store.dart';
import '../datasources/verse_fetcher.dart';
import 'audio_repository_impl.dart';

class ListeningRepositoryImpl implements ListeningRepository {
  ListeningRepositoryImpl({
    required VerseFetcher fetcher,
    required SurahFilesStore store,
    required AudioLocalDataSource files,
    required AudioRepositoryImpl audio,
    required SharedPreferences prefs,
    required bool Function() isOn,
    AudioCacheKeeper? cache,
    Future<Directory> Function() temporary = getTemporaryDirectory,
  }) : _fetcher = fetcher,
       _store = store,
       _files = files,
       _audio = audio,
       _prefs = prefs,
       _isOn = isOn,
       _cache = cache,
       _temporary = temporary;

  /// Also read by the fetcher, before this repository exists.
  static const String mobileDataKey = 'listen_on_mobile_data';

  final VerseFetcher _fetcher;
  final SurahFilesStore _store;
  final AudioLocalDataSource _files;
  final AudioRepositoryImpl _audio;
  final SharedPreferences _prefs;
  final bool Function() _isOn;
  final AudioCacheKeeper? _cache;
  final Future<Directory> Function() _temporary;

  @override
  bool get isOn => _isOn();

  @override
  bool get isMobileDataAllowed => _prefs.getBool(mobileDataKey) ?? false;

  @override
  bool needsAnswer(int bytes) => _fetcher.needsAnswer(bytes);

  @override
  Future<void> allowMobileData(bool isAllowed) async {
    await _prefs.setBool(mobileDataKey, isAllowed);
    _fetcher.wake();
  }

  @override
  Future<ArrivingAudio> open(
    String reciterId,
    int surah, {
    AudioMode? mode,
    Set<int>? ayahs,
    int from = 0,
  }) async {
    final heard = mode ?? await _audio.modeOf(reciterId);
    await _audio.beforePlaying?.call(reciterId, surah);
    final archives = archivesFor(reciterId, heard);
    _cache?.hold(archives, surah);
    final VerseRequest request;
    try {
      request = await _fetcher.open(
        surah: surah,
        archives: archives,
        ayahs: ayahs,
        from: from,
      );
    } catch (_) {
      _cache?.release(archives, surah);
      rethrow;
    }
    // Someone who listens to a reciter keeps him, even if the reciter offered
    // at first changes later. Not before: nothing may have come.
    await _audio.keepSelection();
    return _ArrivingSurahAudio(
      this,
      reciterId,
      heard,
      request,
      from,
      (await _temporary()).path,
    );
  }

  @override
  Future<void> prepare(String reciterId, int surah) async => _fetcher.prepare(
    surah: surah,
    archives: archivesFor(reciterId, await _audio.modeOf(reciterId)),
  );

  @override
  Future<List<AyahAudio>> versesThere(
    String reciterId,
    int surah, {
    AudioMode? mode,
    Set<int>? ayahs,
  }) async {
    await _audio.beforePlaying?.call(reciterId, surah);
    return _versesThere(reciterId, surah, mode: mode, ayahs: ayahs);
  }

  Future<List<AyahAudio>> _versesThere(
    String reciterId,
    int surah, {
    AudioMode? mode,
    Set<int>? ayahs,
  }) async {
    final heard = mode ?? await _audio.modeOf(reciterId);
    final own = await _files.versesThere(reciterId, surah);
    final wolof = needsWolofArchive(reciterId, heard)
        ? {
            for (final audio in await _files.versesThere(
              wolofArchiveFor(reciterId),
              surah,
            ))
              audio.ayahNumber: audio,
          }
        : null;
    final wanted = [
      for (final audio in own)
        if ((ayahs?.contains(audio.ayahNumber) ?? true) &&
            (wolof == null ||
                audio.ayahNumber == 0 ||
                wolof.containsKey(audio.ayahNumber)))
          audio,
    ];
    if (wanted.isEmpty) return const [];
    return _audio.asHeard(wanted, [...?wolof?.values], surah, heard);
  }

  @override
  Future<Set<int>> completeSurahs(String reciterId) async {
    final archives = archivesFor(reciterId, await _audio.modeOf(reciterId));
    Set<int>? common;
    for (final id in archives) {
      final complete = {
        ...await _files.getDownloadedSurahs(id),
        for (final surah in await _files.surahFolders(id))
          if ((await _store.read(id, surah))?.isComplete ?? false) surah,
      };
      common = common?.intersection(complete) ?? complete;
    }
    return common ?? const {};
  }
}

class _ArrivingSurahAudio implements ArrivingAudio {
  _ArrivingSurahAudio(
    this._repository,
    this._reciterId,
    this._mode,
    this._request,
    this._next,
    this._temporary,
  ) {
    _arrivalsOnDisk = _repository._fetcher.arrivals.listen((arrival) {
      final (archiveId, surah, ayah) = arrival;
      if (surah == _request.surah && _request.archives.contains(archiveId)) {
        _notice(ayah);
      }
    });
    _blocksOfRequest = _request.blocks.listen((_) => _blocks.add(block));
  }

  /// Prepared at once, apart from the verse the player waits for.
  static const int _batch = 20;

  final ListeningRepositoryImpl _repository;
  final String _reciterId;
  final AudioMode _mode;
  final VerseRequest _request;
  final String _temporary;

  late final StreamSubscription<(String, int, int)> _arrivalsOnDisk;
  late final StreamSubscription<FetchBlock?> _blocksOfRequest;
  late final StreamController<AyahAudio> _arrivals = StreamController(
    onListen: _prepareThere,
  );
  final StreamController<FetchBlock?> _blocks = StreamController.broadcast();

  /// The verse to prepare first.
  int _next;
  final Set<int> _toPrepare = {};
  final Set<int> _given = {};
  bool _isPreparing = false;
  bool _isLeft = false;
  bool _isCancelled = false;
  FetchBlock? _failure;

  VerseFetcher get _fetcher => _repository._fetcher;

  /// The introduction of Imam Sarr begins in Arabic.
  Set<int> get _heardAyahs => {
    for (final ayah in _request.versesOf(_reciterId))
      if (ayah > 0 || _mode != AudioMode.wolofOnly) ayah,
  };

  @override
  Future<List<AyahAudio>> get verses async {
    await _request.known;
    final surah = _request.surah;
    final folder = switch (_mode) {
      // Nothing to cut in his Wolof alone.
      _ when isWolofArchive(_reciterId) => null,
      AudioMode.wolofOnly => p.join(_temporary, wolofOnlyFolder, _reciterId),
      _ when needsWolofArchive(_reciterId, _mode) => p.join(
        _temporary,
        joinedFolder,
        _reciterId,
      ),
      _ => null,
    };
    return [
      for (final ayah in _heardAyahs.toList()..sort())
        AyahAudio(
          surahNumber: surah,
          ayahNumber: ayah,
          reciterId: _reciterId,
          localPath: folder == null
              ? await _repository._store.pathOf(_reciterId, surah, ayah)
              : p.join(
                  folder,
                  '$surah'.padLeft(3, '0'),
                  SurahFilesStore.fileName(surah, ayah),
                ),
        ),
    ];
  }

  @override
  bool isThere(int ayah) => _request.archives.every(
    (id) =>
        _request.thereOf(id).contains(ayah) || ayah == 0 && isWolofArchive(id),
  );

  @override
  bool get isComplete => _request.isDone;

  @override
  int get missingBytes => _request.missingBytes;

  @override
  void start() {
    final cache = _repository._cache;
    if (cache == null) return _fetcher.start(_request);
    unawaited(
      cache
          .makeRoomFor(
            reciterId: _reciterId,
            surah: _request.surah,
            mode: _mode,
            missingBytes: _request.missingBytes,
            isWhole: _request.ayahs == null,
          )
          .whenComplete(() {
            // Left, it comes all the same.
            if (!_isCancelled) _fetcher.start(_request);
          }),
    );
  }

  @override
  Stream<AyahAudio> get arrivals => _arrivals.stream;

  @override
  void need(int ayah) {
    _next = ayah;
    _fetcher.need(_request, ayah);
  }

  @override
  void heard(int ayah) {
    _next = ayah;
    _fetcher.heard(_request, ayah);
  }

  @override
  void answer({required bool accepts}) =>
      _fetcher.answer(_request, accepts: accepts);

  @override
  void retry() {
    _failure = null;
    _fetcher.retry(_request);
    _blocks.add(block);
    unawaited(_prepare());
  }

  @override
  FetchBlock? get block => _failure ?? _request.block;

  @override
  Stream<FetchBlock?> get blocks => _blocks.stream;

  @override
  Stream<void> get progress => _request.progress;

  @override
  Future<void> get done => _request.done;

  @override
  void leave() {
    if (_isLeft) return;
    _isLeft = true;
    _repository._cache?.release(_request.archives, _request.surah);
    unawaited(_arrivalsOnDisk.cancel());
    unawaited(_blocksOfRequest.cancel());
    unawaited(_arrivals.close());
    unawaited(_blocks.close());
  }

  @override
  void cancel() {
    _isCancelled = true;
    leave();
    _fetcher.cancel(_request);
  }

  Future<void> _prepareThere() async {
    try {
      await _request.known;
    } on FetchException {
      return; // Told by [blocks].
    }
    _heardAyahs.forEach(_notice);
  }

  void _notice(int ayah) {
    if (_isLeft || !_arrivals.hasListener) return;
    if (_given.contains(ayah) || !_heardAyahs.contains(ayah)) return;
    if (!isThere(ayah)) return;
    _toPrepare.add(ayah);
    // Those of the same moment go together.
    scheduleMicrotask(() => unawaited(_prepare()));
  }

  Future<void> _prepare() async {
    if (_isPreparing) return;
    _isPreparing = true;
    try {
      while (_toPrepare.isNotEmpty && !_isLeft && _failure == null) {
        final waiting = _toPrepare.toList()..sort();
        final ordered = [
          ...waiting.where((ayah) => ayah >= _next),
          ...waiting.where((ayah) => ayah < _next),
        ];
        final batch = ordered.first == _next && !_given.contains(_next)
            ? [_next]
            : ordered.take(_batch).toList();
        final files = await _repository._versesThere(
          _reciterId,
          _request.surah,
          mode: _mode,
          ayahs: batch.toSet(),
        );
        if (_isLeft) return;
        _toPrepare.removeAll(batch);
        for (final file in files) {
          if (_given.add(file.ayahNumber)) _arrivals.add(file);
        }
      }
    } on FileSystemException catch (e) {
      log('Verses not prepared: $e');
      _failure = FetchBlock.noSpace;
      if (!_isLeft) _blocks.add(block);
    } finally {
      _isPreparing = false;
    }
  }
}
