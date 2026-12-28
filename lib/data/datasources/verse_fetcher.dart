import 'dart:async';
import 'dart:developer' show log;
import 'dart:io';
import 'dart:math' show max, min;

import 'package:dio/dio.dart' show CancelToken;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:quran/quran.dart' as quran;

import '../../core/services/audio_network.dart';
import '../../domain/entities/arriving_audio.dart';
import 'surah_files_store.dart';
import 'verse_archive_data_source.dart';

/// Where the archive of a surah is, or the list of its files when each verse
/// has its own, at [verseUrl], or the [verses] themselves.
typedef ArchiveAddress = ({
  String url,
  int? bytes,
  int? version,
  String? verseUrl,

  /// The address of each verse, for the voices of Quran Foundation.
  Map<int, String>? verses,
});

/// Fetches the verses of a surah by itself, in the order they are heard.
///
/// One surah at a time: the last one asked for, then the former ones, then
/// what was chosen with « Télécharger ». In an archive whose verses follow
/// each other, they all come in one go; otherwise three at a time.
class VerseFetcher {
  VerseFetcher({
    required VerseArchiveDataSource archives,
    required SurahFilesStore store,
    required AudioNetwork network,
    required this.addressOf,
    required this.isMobileDataAllowed,
    this.keepersOf,
    this.isClosed = _isNeverClosed,
    Future<Directory> Function() temporary = getTemporaryDirectory,
    this.retryDelays = const [
      Duration(seconds: 2),
      Duration(seconds: 5),
      Duration(seconds: 15),
      Duration(seconds: 30),
      Duration(seconds: 60),
    ],
  }) : _archives = archives,
       _store = store,
       _network = network,
       _temporary = temporary {
    _networkChanges = network.changes.listen((kind) {
      _kind = kind;
      wake();
    });
  }

  final VerseArchiveDataSource _archives;
  final SurahFilesStore _store;
  final AudioNetwork _network;
  final Future<Directory> Function() _temporary;

  /// Whether nothing more of this voice may be fetched.
  final bool Function(String archiveId) isClosed;

  static bool _isNeverClosed(String archiveId) => false;

  /// Null for a surah that is not online.
  final Future<ArchiveAddress?> Function(String archiveId, int surah) addressOf;

  /// What the person answered the first time, for less than [mobileLimit].
  final bool Function() isMobileDataAllowed;

  /// Who keeps an older download, which has no manifest.
  final Future<Set<String>> Function(String archiveId, int surah)? keepersOf;
  final List<Duration> retryDelays;

  /// Above it, the person is asked each time.
  static const int mobileLimit = 20 * 1000 * 1000;

  /// How many verses still come, meanwhile, ahead of the one being heard.
  static const int versesAhead = 5;
  static const int _atOnce = 3;
  static const int _maxDamages = 3;
  static const int _explicitFailures = 3;

  /// The most urgent first.
  final List<VerseRequest> _requests = [];
  final List<_Run> _running = [];
  final Map<(String, int), ArchiveIndex> _indexes = {};
  final Map<(String, int), Future<ArchiveIndex>> _beingRead = {};
  final Map<(String, int, int), int> _damages = {};
  final StreamController<(String, int, int)> _arrivals =
      StreamController.broadcast(sync: true);

  late final StreamSubscription<NetworkKind> _networkChanges;
  NetworkKind? _kind;
  Timer? _retry;
  int _failures = 0;

  /// Archive, surah and verse of each file that has just been written.
  Stream<(String, int, int)> get arrivals => _arrivals.stream;

  Future<void> dispose() async {
    _retry?.cancel();
    await _networkChanges.cancel();
    for (final request in [..._requests]) {
      cancel(request);
    }
  }

  /// Looks at what [archives] hold of [surah], here and online. Nothing is
  /// downloaded before [start]. Without [ayahs], the whole surah is wanted.
  ///
  /// Throws a [FetchException] when it cannot be known what is missing.
  Future<VerseRequest> open({
    required int surah,
    required List<String> archives,
    Set<int>? ayahs,
    int from = 0,
    bool isExplicit = false,
  }) async {
    _kind = await _network.current();
    final request = VerseRequest._(
      surah: surah,
      archives: archives,
      ayahs: ayahs,
      origin: from,
      isExplicit: isExplicit,
    );
    await _open(request);
    return request;
  }

  Future<void> _open(VerseRequest request, {bool isAgain = false}) async {
    try {
      await Future.wait([
        for (final id in request.archives)
          _openArchive(request, id, isAgain: isAgain),
      ], eagerError: true);
    } on FetchException {
      rethrow;
    } catch (e) {
      throw FetchException(_blockOf(e), e);
    }
  }

  FetchBlock _blockOf(Object error) => switch (error) {
    ArchiveNotFound() => FetchBlock.unavailable,
    FormatException() => FetchBlock.failed,
    FileSystemException() => FetchBlock.noSpace,
    _ => FetchBlock.offline,
  };

  /// [isAgain] once the contents of the archive are needed to go on.
  Future<void> _openArchive(
    VerseRequest request,
    String id, {
    required bool isAgain,
  }) async {
    final surah = request.surah;
    final manifest = await _store.read(id, surah);
    final address = await addressOf(id, surah);
    final isOffline = _kind == NetworkKind.offline;
    if (manifest != null) {
      // One the app fetched by itself follows the corrections; one the person
      // downloaded is offered again on its own page.
      // What Quran Foundation changed is replaced in both.
      final isOutdated =
          address != null &&
          (address.verses != null
              ? _indexOfAddresses(surah, address).fingerprint !=
                    manifest.archive
              : address.version != manifest.version &&
                    manifest.keepFor.isEmpty);
      if (manifest.isComplete && !(isOutdated && !isOffline)) {
        request._holds(id, manifest.expected, manifest.verses.keys);
        return;
      }
      // What is there plays at once, and the archive is looked at meanwhile.
      // On mobile data, the weight of what is missing must be known before.
      final wanted = manifest.expected.where(
        (ayah) => request.ayahs?.contains(ayah) ?? true,
      );
      if (!isAgain &&
          manifest.expected.isNotEmpty &&
          (isOffline ||
              !isOutdated &&
                  (_kind == NetworkKind.wifi ||
                      wanted.every(manifest.verses.containsKey)))) {
        request._holds(
          id,
          manifest.expected,
          manifest.verses.keys,
          isWhole: false,
        );
        return;
      }
    } else {
      final there = await _store.versesWithoutManifest(id, surah);
      final all = {
        for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) ayah,
      };
      if (there.containsAll(all)) {
        request._holds(id, there, there);
        return;
      }
      if (!isAgain && isOffline && there.isNotEmpty) {
        request._holds(id, {...there, ...all}, there, isWhole: false);
        return;
      }
    }

    if (isClosed(id)) throw const FetchException(FetchBlock.closed);
    if (isOffline) throw const FetchException(FetchBlock.offline);
    if (address == null) throw const FetchException(FetchBlock.unavailable);

    final ArchiveIndex index;
    final former = _indexes[(id, surah)];
    if (former != null &&
        address.bytes != null &&
        former.totalBytes != address.bytes) {
      _indexes.remove((id, surah));
    }
    try {
      index = await _indexOf(id, surah, address);
    } on PartsNotServed catch (e) {
      final bytes = e.totalBytes ?? address.bytes ?? mobileLimit + 1;
      if (bytes > VerseArchiveDataSource.maxArchiveBytes) {
        throw const FormatException('An archive of this size is not one');
      }
      request._wholeBytes[id] = bytes;
      return;
    }
    await _begin(request, id, index, address.version);
  }

  Future<ArchiveIndex> _indexOf(
    String id,
    int surah,
    ArchiveAddress address,
  ) async {
    final key = (id, surah);
    if (address.verses != null) {
      return _indexes[key] = _indexOfAddresses(surah, address);
    }
    if (_indexes[key] case final index?) return index;
    final reading = _beingRead[key] ??= switch (address.verseUrl) {
      final verseUrl? => _archives.openList(address.url, verseUrl, surah),
      null => _archives.open(address.url, surah, knownBytes: address.bytes),
    };
    try {
      return _indexes[key] = await reading;
    } finally {
      if (identical(_beingRead[key], reading)) _beingRead.remove(key);
    }
  }

  static ArchiveIndex _indexOfAddresses(int surah, ArchiveAddress address) =>
      VerseArchiveDataSource.ofAddresses(
        address.verses!,
        surah,
        surahBytes: address.bytes,
      );

  /// Someone may be about to hear this surah: reads the contents of its
  /// archives, 64 KB each, so that the first sound comes sooner. Only on
  /// Wi-Fi.
  Future<void> prepare({
    required int surah,
    required List<String> archives,
  }) async {
    if (await _network.current() != NetworkKind.wifi) return;
    await Future.wait([
      for (final id in archives)
        () async {
          try {
            final there =
                await _store.read(id, surah) != null ||
                (await _store.versesWithoutManifest(id, surah)).isNotEmpty;
            final address = there ? null : await addressOf(id, surah);
            if (address == null) return;
            await _indexOf(id, surah, address);
          } catch (e) {
            log('Contents of $id $surah not read: $e');
          }
        }(),
    ]);
  }

  Future<void> _begin(
    VerseRequest request,
    String id,
    ArchiveIndex index,
    int? version,
  ) async {
    final manifest = await _store.begin(
      id,
      request.surah,
      index,
      version: version,
      keepFor: await keepersOf?.call(id, request.surah) ?? const {},
    );
    request
      .._indexes[id] = index
      .._holds(
        id,
        manifest.expected,
        manifest.verses.keys,
        isWhole: manifest.isComplete,
      );
  }

  /// Starts to download what [request] misses, before anything else. It goes
  /// on after the player has left the surah.
  void start(VerseRequest request) {
    if (request._isStarted) return;
    request._isStarted = true;
    if (request.isExplicit) {
      _requests.add(request);
    } else {
      // The same surah asked for again: the new request does its work.
      if (request.ayahs == null) {
        for (final other in [..._requests]) {
          if (!other.isExplicit &&
              other.surah == request.surah &&
              request.archives.toSet().containsAll(other.archives)) {
            _requests.remove(other);
          }
        }
      }
      _requests.insert(0, request);
    }
    _rearrange();
  }

  void cancel(VerseRequest request) {
    _requests.remove(request);
    request._wholeToken?.cancel();
    for (final run in _running) {
      if (identical(run.request, request)) run.token.cancel();
    }
    _pump();
  }

  /// Downloads what is missing of a surah, chosen with « Télécharger ».
  Future<void> fetchAll(
    String archiveId,
    int surah, {
    void Function(double progress)? onProgress,
  }) async {
    final request = await open(
      surah: surah,
      archives: [archiveId],
      isExplicit: true,
    );
    final total = request.missingBytes;
    final progress = request.progress.listen((_) {
      if (total > 0) onProgress?.call(1 - request.missingBytes / total);
    });
    try {
      start(request);
      await request.done;
    } finally {
      await progress.cancel();
    }
  }

  /// Whether verses of this surah are being downloaded, or wait for it.
  bool isComing(String archiveId, int surah) =>
      _running.any(
        (run) =>
            !run.token.isCancelled &&
            run.archiveId == archiveId &&
            run.request.surah == surah,
      ) ||
      _requests.any(
        (request) =>
            request._failure == null &&
            request.surah == surah &&
            request.archives.contains(archiveId),
      );

  /// Gives up the surahs the app fetches by itself and nobody listens to any
  /// more. What has come stays, and the rest comes the next time.
  void stopUnless(bool Function(String archiveId, int surah) isNeeded) {
    for (final request in [..._requests]) {
      if (request.isExplicit ||
          request.archives.any((id) => isNeeded(id, request.surah))) {
        continue;
      }
      cancel(request);
    }
  }

  /// What the app still has to write by itself.
  int get comingBytes => _requests
      .where((request) => !request.isExplicit && request._failure == null)
      .fold(0, (sum, request) => sum + request.missingBytes);

  /// Before the files of a surah are replaced or deleted.
  void forget(String archiveId, int surah) {
    _indexes.remove((archiveId, surah));
    _beingRead.remove((archiveId, surah));
    for (final request in [..._requests]) {
      if (request.surah == surah && request.archives.contains(archiveId)) {
        request._fail(FetchBlock.unavailable);
        cancel(request);
      }
    }
  }

  /// The player waits for this verse: it comes before the others.
  void need(VerseRequest request, int ayah) {
    request
      .._origin = ayah
      .._heard = ayah;
    _rearrange();
  }

  /// The verse being heard: the next ones follow it.
  void heard(VerseRequest request, int ayah) {
    if (request._heard == ayah) return;
    request
      .._origin = ayah
      .._heard = ayah;
    _pump();
  }

  /// Whether to ask the person before downloading so much.
  bool needsAnswer(int bytes) =>
      _kind == NetworkKind.mobile &&
      bytes > 0 &&
      !(isMobileDataAllowed() && bytes <= mobileLimit);

  /// The person answered about mobile data, for this surah.
  void answer(VerseRequest request, {required bool accepts}) {
    request._mobileData = accepts;
    wake();
  }

  /// The connection may be back, or a new answer was given: tries at once.
  void wake() {
    _retry?.cancel();
    _retry = null;
    _failures = 0;
    _pump();
  }

  /// Tries again what failed for good.
  void retry(VerseRequest request) {
    _damages.removeWhere((key, _) => key.$2 == request.surah);
    request
      .._failure = null
      .._isStarted = true;
    if (!_requests.contains(request) && !request.isDone) {
      _requests.insert(0, request);
    }
    wake();
  }

  /// The request whose turn it is: the first that nothing stops.
  VerseRequest? get _first => _requests
      .where((request) => request.block == null && !request.isDone)
      .firstOrNull;

  /// Something more urgent came: stops what is not useful to it now.
  void _rearrange() {
    final first = _first;
    if (first != null) {
      final awaited = first._isAwaited;
      for (final run in _running) {
        final ayah = run.current;
        final isUseful =
            first._misses(run.archiveId, run.request.surah, ayah) &&
            (!awaited || ayah == first._origin);
        if (!isUseful) run.token.cancel();
      }
    }
    _pump();
  }

  bool _isPumping = false;

  void _pump() {
    if (_isPumping) return;
    _isPumping = true;
    try {
      for (final request in [..._requests]) {
        if (request._failure != null) continue;
        if (request.isDone) {
          _finish(request);
          continue;
        }
        final block = _launch(request);
        request._setBlock(block);
        // What cannot come now leaves its turn to the next one.
        if (block == null) break;
      }
    } finally {
      _isPumping = false;
    }
  }

  void _finish(VerseRequest request) {
    _requests.remove(request);
    request
      .._setBlock(null)
      .._end();
  }

  /// Starts what may start for [request]. Returns what stops it, or null when
  /// something is on its way.
  FetchBlock? _launch(VerseRequest request) {
    if (request._isOpening) return null;
    if (_retry != null) return FetchBlock.offline;
    final unopened = request.archives
        .where((id) => request._needsOpening(id))
        .toList();
    if (unopened.isNotEmpty) {
      if (_kind == NetworkKind.offline) return FetchBlock.offline;
      if (request._wholeBytes.isNotEmpty) return _launchWhole(request);
      unawaited(_reopen(request));
      return null;
    }

    final tasks = request._tasks();
    final missing = request.missingBytes;
    final atOnce = request._isAwaited ? request.archives.length : _atOnce;
    FetchBlock? block;
    for (final (archiveId, verse) in tasks) {
      final running = _running.where((run) => !run.token.isCancelled).length;
      if (running >= atOnce) break;
      if (_isClaimed(archiveId, request.surah, verse.ayah)) continue;
      block = _verdict(request, archiveId, verse.ayah, missing);
      if (block != null) break;
      final run = _Run(
        request: request,
        archiveId: archiveId,
        index: request._indexes[archiveId]!,
        verses: VerseArchiveDataSource.runFrom(
          verse,
          tasks
              .skipWhile((task) => !identical(task.$2, verse))
              .skip(1)
              .where((task) => task.$1 == archiveId)
              .map((task) => task.$2)
              .takeWhile(
                (next) =>
                    !_isClaimed(archiveId, request.surah, next.ayah) &&
                    _verdict(request, archiveId, next.ayah, missing) == null,
              ),
        ),
      );
      _running.add(run);
      unawaited(_download(run));
    }
    return _running.isEmpty ? block : null;
  }

  bool _isClaimed(String archiveId, int surah, int ayah) => _running.any(
    (run) =>
        !run.token.isCancelled &&
        run.archiveId == archiveId &&
        run.request.surah == surah &&
        run.remaining.any((verse) => verse.ayah == ayah),
  );

  /// Whether this verse may be downloaded now, looked at before each one.
  FetchBlock? _verdict(
    VerseRequest request,
    String archiveId,
    int ayah, [
    int? missingBytes,
  ]) {
    // Already paid for.
    if (request._indexes[archiveId]?.file != null) return null;
    switch (_kind) {
      case NetworkKind.offline:
        return FetchBlock.offline;
      case NetworkKind.wifi || null:
        return null;
      case NetworkKind.mobile:
        if (request.isExplicit || request._mobileData == true) return null;
        if (request._mobileData == null && isMobileDataAllowed()) {
          if ((missingBytes ?? request.missingBytes) <= mobileLimit) {
            return null;
          }
          final ahead = ayah - request._heard;
          if (ayah >= 0 && ahead >= 0 && ahead <= versesAhead) return null;
        }
        return FetchBlock.mobileData;
    }
  }

  Future<void> _reopen(VerseRequest request) async {
    request._isOpening = true;
    try {
      await _open(request, isAgain: true);
    } on FetchException catch (e) {
      if (e.block == FetchBlock.offline) {
        _backOff(request);
      } else {
        _giveUp(request, e.block);
      }
    } finally {
      request._isOpening = false;
      _pump();
    }
  }

  Future<void> _download(_Run run) async {
    final request = run.request;
    final surah = request.surah;
    try {
      await for (final (verse, bytes) in _archives.read(
        run.index,
        run.verses,
        cancelToken: run.token,
      )) {
        await _store.save(
          run.archiveId,
          surah,
          verse,
          bytes,
          archive: run.index.fingerprint,
        );
        run.done++;
        _failures = 0;
        _arrived(run.archiveId, surah, verse.ayah);
        if (run.remaining.isEmpty || !_goesOn(run)) break;
      }
    } on ArchiveChanged {
      if (run.token.isCancelled) return;
      _readAgain(request, run.archiveId);
      _backOff(request);
    } on DamagedVerse catch (e) {
      final key = (run.archiveId, surah, e.ayah);
      final times = _damages[key] = (_damages[key] ?? 0) + 1;
      log('Verse not kept ($times): $e');
      // A whole archive is not paid for twice.
      if (times >= _maxDamages || run.index.file != null) {
        _giveUp(request, FetchBlock.failed);
      } else {
        _readAgain(request, run.archiveId);
      }
    } on FileSystemException catch (e) {
      log('Verse not written: $e');
      _giveUp(request, FetchBlock.noSpace);
    } on ArchiveNotFound {
      _giveUp(request, FetchBlock.unavailable);
    } on PartsNotServed catch (e) {
      request._indexes.remove(run.archiveId);
      _indexes.remove((run.archiveId, surah));
      request._wholeBytes[run.archiveId] = e.totalBytes ?? run.index.totalBytes;
    } catch (e) {
      if (!run.token.isCancelled) _backOff(request);
    } finally {
      _running.remove(run);
      final file = run.index.file;
      if (file != null &&
          (request._failure != null || !request._missesFrom(run.archiveId))) {
        _indexes.remove((run.archiveId, surah));
        await _deleteFile(file);
      }
      _pump();
    }
  }

  /// Whether the next verse of a run is still what should come now.
  bool _goesOn(_Run run) {
    final first = _first;
    return first != null &&
        first._misses(run.archiveId, run.request.surah, run.current) &&
        !run.token.isCancelled &&
        _verdict(first, run.archiveId, run.current) == null;
  }

  /// The contents of the archive are looked at again before the next verse.
  void _readAgain(VerseRequest request, String archiveId) {
    _indexes.remove((archiveId, request.surah));
    request._indexes.remove(archiveId);
    request._whole.remove(archiveId);
  }

  void _arrived(String archiveId, int surah, int ayah) {
    for (final request in _requests) {
      if (request.surah == surah) request._there[archiveId]?.add(ayah);
    }
    _arrivals.add((archiveId, surah, ayah));
    for (final request in _requests) {
      if (request.surah == surah) request._progress.add(null);
    }
  }

  /// The archive cannot be read verse by verse: it comes whole, if its weight
  /// is accepted, and all its verses are kept, since they are paid for.
  FetchBlock? _launchWhole(VerseRequest request) {
    final MapEntry(key: id) = request._wholeBytes.entries.first;
    // No « five verses ahead » here: it is all or nothing.
    if (_verdict(request, id, -1) case final block?) return block;
    unawaited(_downloadWhole(request, id));
    return null;
  }

  Future<void> _downloadWhole(VerseRequest request, String id) async {
    request._isOpening = true;
    final surah = request.surah;
    File? file;
    try {
      final address = await addressOf(id, surah);
      if (address == null) throw const ArchiveNotFound('');
      file = File(
        p.join(
          (await _temporary()).path,
          'whole_${id}_${'$surah'.padLeft(3, '0')}.zip',
        ),
      );
      await _archives.downloadWhole(
        address.url,
        file,
        cancelToken: request._wholeToken = CancelToken(),
        onReceived: (bytes) {
          request
            .._wholeReceived = bytes
            .._progress.add(null);
        },
      );
      final index = await VerseArchiveDataSource.openFile(
        file,
        address.url,
        surah,
      );
      request
        .._keepAll.add(id)
        .._wholeBytes.remove(id)
        .._wholeReceived = 0;
      _indexes[(id, surah)] = index;
      await _begin(request, id, index, address.version);
      file = null;
      // It is paid for: nobody downloads it again.
      for (final other in _requests) {
        if (other.surah == surah) other._wholeBytes.remove(id);
      }
    } on ArchiveNotFound {
      _giveUp(request, FetchBlock.unavailable);
    } on FormatException {
      _giveUp(request, FetchBlock.failed);
    } on FileSystemException {
      _giveUp(request, FetchBlock.noSpace);
    } catch (_) {
      if (_requests.contains(request)) _backOff(request);
    } finally {
      if (file != null) await _deleteFile(file);
      request
        .._wholeToken = null
        .._isOpening = false;
      _pump();
    }
  }

  Future<void> _deleteFile(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } on FileSystemException catch (e) {
      log('Archive not deleted: $e');
    }
  }

  void _giveUp(VerseRequest request, FetchBlock block) {
    request._fail(block);
    for (final run in _running) {
      if (identical(run.request, request)) run.token.cancel();
    }
  }

  /// The connection fails: tries again by itself, less and less often.
  void _backOff(VerseRequest request) {
    if (_retry != null) return;
    final delay = retryDelays[min(_failures, retryDelays.length - 1)];
    _failures++;
    // Someone waits in front of a download he asked for.
    if (request.isExplicit && _failures >= _explicitFailures) {
      _failures = 0;
      _giveUp(request, FetchBlock.offline);
      return;
    }
    _retry = Timer(delay, () async {
      _kind = await _network.current();
      _retry = null;
      _pump();
    });
  }
}

/// A surah to fetch, or some of its verses, in one archive or two.
class VerseRequest {
  VerseRequest._({
    required this.surah,
    required this.archives,
    required this.ayahs,
    required int origin,
    required this.isExplicit,
  }) : _origin = origin,
       _heard = origin;

  final int surah;
  final List<String> archives;

  /// Null for the whole surah.
  final Set<int>? ayahs;

  /// Chosen with « Télécharger ».
  final bool isExplicit;

  final Map<String, ArchiveIndex> _indexes = {};
  final Map<String, Set<int>> _expected = {};
  final Map<String, Set<int>> _there = {};

  /// The archives that have nothing to download.
  final Set<String> _whole = {};

  /// Those that came whole: every verse is kept, even not asked for.
  final Set<String> _keepAll = {};

  /// The weight of those that only come whole.
  final Map<String, int> _wholeBytes = {};
  int _wholeReceived = 0;
  CancelToken? _wholeToken;

  int _origin;
  int _heard;
  bool? _mobileData;
  bool _isStarted = false;
  bool _isOpening = false;
  FetchBlock? _failure;
  FetchBlock? _block;
  final Completer<void> _done = Completer<void>();
  final Completer<void> _known = Completer<void>();
  final StreamController<FetchBlock?> _blocks = StreamController.broadcast();
  final StreamController<void> _progress = StreamController.broadcast();

  /// Completes once everything asked for is there. Fails with a
  /// [FetchException] when it cannot come, until [VerseFetcher.retry].
  Future<void> get done => _done.future;

  /// Completes once [versesOf] is known: at once, unless the archive has to
  /// come whole first.
  Future<void> get known => _known.future;

  /// Why nothing comes, or null while all is well.
  FetchBlock? get block => _failure ?? _block;
  Stream<FetchBlock?> get blocks => _blocks.stream;
  Stream<void> get progress => _progress.stream;

  /// Every verse this archive should have, among those asked for.
  Set<int> versesOf(String archiveId) => {
    for (final ayah in _expected[archiveId] ?? const <int>{})
      if (ayahs?.contains(ayah) ?? true) ayah,
  };

  Set<int> _wantedOf(String archiveId) => _keepAll.contains(archiveId)
      ? _expected[archiveId]!
      : versesOf(archiveId);

  Set<int> thereOf(String archiveId) => _there[archiveId] ?? const {};

  bool get isDone =>
      _wholeBytes.isEmpty &&
      archives.every(
        (id) =>
            _expected.containsKey(id) &&
            _wantedOf(id).every(_there[id]!.contains),
      );

  /// What is still to be downloaded.
  int get missingBytes => max(
    0,
    _wholeBytes.values.fold(0, (sum, bytes) => sum + bytes) -
        _wholeReceived +
        [
          for (final (_, verse) in _tasks()) verse.packedBytes,
        ].fold(0, (sum, bytes) => sum + bytes),
  );

  void _holds(
    String id,
    Iterable<int> expected,
    Iterable<int> there, {
    bool isWhole = true,
  }) {
    _expected[id] = {...expected};
    _there[id] = {...there};
    if (isWhole) _whole.add(id);
    if (archives.every(_expected.containsKey) && !_known.isCompleted) {
      _known.complete();
    }
  }

  bool _needsOpening(String id) =>
      !_whole.contains(id) && !_indexes.containsKey(id);

  /// The introduction comes before its surah, unless listening starts later.
  bool get _isAwaited => _tasks().any((task) => task.$2.ayah == _origin);

  bool _misses(String archiveId, int ofSurah, int ayah) =>
      ofSurah == surah &&
      (_keepAll.contains(archiveId) || (ayahs?.contains(ayah) ?? true)) &&
      (_expected[archiveId]?.contains(ayah) ?? false) &&
      !_there[archiveId]!.contains(ayah);

  bool _missesFrom(String archiveId) =>
      _wantedOf(archiveId).any((ayah) => !_there[archiveId]!.contains(ayah));

  /// What is missing, in the order it is heard: from the verse being heard to
  /// the end, then what comes before.
  List<(String, ArchivedVerse)> _tasks() {
    final all = {for (final id in archives) ..._wantedOf(id)}.toList()..sort();
    return [
      for (final ayah in [
        ...all.where((ayah) => ayah >= _origin),
        ...all.where((ayah) => ayah < _origin),
      ])
        for (final id in archives)
          if (_misses(id, surah, ayah))
            if (_indexes[id]?.verses[ayah] case final verse?) (id, verse),
    ];
  }

  void _setBlock(FetchBlock? block) {
    if (block == _block) return;
    _block = block;
    _blocks.add(this.block);
  }

  void _fail(FetchBlock block) {
    _failure = block;
    _wholeToken?.cancel();
    _blocks.add(block);
    final error = FetchException(block);
    for (final completer in [_done, _known]) {
      if (completer.isCompleted) continue;
      completer.future.ignore();
      completer.completeError(error);
    }
  }

  void _end() {
    if (!_done.isCompleted) _done.complete();
  }
}

/// Verses that come one after the other in one request.
class _Run {
  _Run({
    required this.request,
    required this.archiveId,
    required this.index,
    required this.verses,
  });

  final VerseRequest request;
  final String archiveId;
  final ArchiveIndex index;
  final List<ArchivedVerse> verses;
  final CancelToken token = CancelToken();
  int done = 0;

  Iterable<ArchivedVerse> get remaining => verses.skip(done);

  /// The verse on its way.
  int get current => verses[min(done, verses.length - 1)].ayah;
}
