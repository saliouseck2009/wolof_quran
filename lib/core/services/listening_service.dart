import 'dart:async';
import 'dart:developer' show log;

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:rxdart/rxdart.dart';

import '../../domain/entities/arriving_audio.dart';
import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/ayah_audio.dart';
import '../../domain/repositories/audio_repository.dart';
import '../../domain/repositories/listening_repository.dart';
import 'audio_player_service.dart';

/// Asks whether these bytes may come through mobile data.
typedef AskMobileData = Future<bool> Function(int bytes);

/// The surah being heard, while some of its verses are missing.
class ListeningStatus extends Equatable {
  const ListeningStatus({
    required this.reciterId,
    required this.surahNumber,
    required this.isWaiting,
    this.block,
    this.missingBytes = 0,
  });

  final String reciterId;
  final int surahNumber;

  /// Whether the sound stopped at a verse that is not there.
  final bool isWaiting;
  final FetchBlock? block;

  /// Only told with [FetchBlock.mobileData], to be shown.
  final int missingBytes;

  @override
  List<Object?> get props => [
    reciterId,
    surahNumber,
    isWaiting,
    block,
    missingBytes,
  ];
}

/// Plays what is not on the phone yet: gives the player each verse once it is
/// there, and tells the download which one the player needs.
class ListeningService {
  ListeningService({
    required AudioPlayerService player,
    required ListeningRepository repository,
    required AudioRepository audio,
    this.patience = const Duration(seconds: 8),
  }) : _player = player,
       _repository = repository,
       _audio = audio {
    _lostFiles = _player.lostFiles.listen(_makeAgain);
  }

  final AudioPlayerService _player;
  final ListeningRepository _repository;
  final AudioRepository _audio;

  /// How long someone in front of a screen waits for the connection.
  final Duration patience;

  final _status = BehaviorSubject<ListeningStatus?>.seeded(null);
  final _opening = ValueNotifier<(String, int)?>(null);
  final _failures = PublishSubject<FetchBlock>();
  _Session? _session;
  int _requests = 0;
  (String, DateTime)? _madeAgain;
  late final StreamSubscription<String> _lostFiles;

  bool get isOn => _repository.isOn;

  /// The surahs the app fetched by itself up to their last verse.
  Future<Set<int>> completeSurahs(String reciterId) async =>
      isOn ? await _repository.completeSurahs(reciterId) : const {};

  /// The page of this surah was opened: it may be heard soon.
  void prepare(String reciterId, int surahNumber) {
    if (isOn) unawaited(_repository.prepare(reciterId, surahNumber));
  }

  /// Null when nothing is missing.
  ValueStream<ListeningStatus?> get status => _status.stream;

  /// The reciter and the surah about to be heard, until the player has it.
  ValueListenable<(String, int)?> get opening => _opening;

  /// Why what is heard could not change with the setting.
  Stream<FetchBlock> get failures => _failures.stream;

  /// Plays a surah from [startAyah], or only its verses [ayahs], as soon as
  /// the first one is there. Returns false when the person refused, or asked
  /// for something else meanwhile.
  ///
  /// Without [ask], nothing comes through mobile data unless it was agreed to
  /// before. Throws a [FetchException] when nothing can be heard.
  Future<bool> playSurah({
    required String reciterId,
    required int surahNumber,
    int? startAyah,
    Set<int>? ayahs,
    AudioMode? mode,
    String? surahName,
    AskMobileData? ask,
    bool isPaused = false,
  }) async {
    final request = ++_requests;
    bool isOutdated() => request != _requests;
    _opening.value = (reciterId, surahNumber);
    ArrivingAudio? audio;
    var isPlayed = false;
    try {
      final first = startAyah ?? ayahs?.reduce((a, b) => a < b ? a : b) ?? 0;
      audio = await _repository.open(
        reciterId,
        surahNumber,
        mode: mode,
        ayahs: ayahs,
        from: first,
      );
      if (isOutdated()) return false;
      if (ask != null && _repository.needsAnswer(audio.missingBytes)) {
        final accepts = await ask(audio.missingBytes);
        if (isOutdated()) return false;
        if (accepts) await _repository.allowMobileData(true);
        audio.answer(accepts: accepts);
        final canBegin = audio.isThere(first) || first == 0 && audio.isThere(1);
        if (!accepts && !canBegin) return false;
      }
      audio.start();

      if (audio.isComplete) {
        final files = await _wholeFiles(reciterId, surahNumber, mode, ayahs);
        if (isOutdated()) return false;
        if (files.isEmpty) throw const FetchException(FetchBlock.failed);
        await _playWhole(files, surahName, first, isRange: ayahs != null);
        if (isPaused) await _player.pause();
        return true;
      }

      final verses = await _waitFor(audio, audio.verses);
      if (isOutdated()) return false;
      if (verses.isEmpty) throw const FetchException(FetchBlock.unavailable);
      final ticket = await _player.playArrivingSurah(
        verses: verses,
        ready: const [],
        startAyah: first,
        onNeeded: audio.need,
        surahName: surahName,
        isRange: ayahs != null,
      );
      if (!_player.isArriving(ticket)) return false;
      if (isPaused) await _player.pause();
      _follow(
        _Session(
          audio: audio,
          ticket: ticket,
          reciterId: reciterId,
          surahNumber: surahNumber,
          ayahs: ayahs,
          surahName: surahName,
          expected: verses.length,
        ),
      );
      isPlayed = true;
      return true;
    } finally {
      if (!isPlayed) audio?.leave();
      if (!isOutdated()) _opening.value = null;
    }
  }

  /// The files of these verses, by surah, once they are all there. Null when
  /// the person refused. Throws a [FetchException] when they cannot come.
  ///
  /// [ayahs] gives the verses wanted in each surah.
  Future<List<AyahAudio>?> versesOf(
    String reciterId,
    Map<int, Set<int>> ayahs, {
    AudioMode? mode,
    AskMobileData? ask,
    void Function(double progress)? onProgress,
    Future<void>? cancelled,
  }) async {
    final arriving = <ArrivingAudio>[];
    var isDone = false;
    try {
      for (final MapEntry(key: surah, value: verses) in ayahs.entries) {
        arriving.add(
          await _repository.open(
            reciterId,
            surah,
            mode: mode,
            ayahs: verses,
            from: verses.reduce((a, b) => a < b ? a : b),
          ),
        );
      }
      int missing() =>
          arriving.fold(0, (sum, audio) => sum + audio.missingBytes);
      final total = missing();
      if (_repository.needsAnswer(total)) {
        if (ask == null) throw const FetchException(FetchBlock.mobileData);
        if (!await ask(total)) return null;
        await _repository.allowMobileData(true);
        for (final audio in arriving) {
          audio.answer(accepts: true);
        }
      }
      // Told once at the start: there is something to wait for.
      if (total > 0) onProgress?.call(0);
      final progress = [
        for (final audio in arriving)
          audio.progress.listen((_) {
            if (total > 0) onProgress?.call(1 - missing() / total);
          }),
      ];
      // The last one started goes first.
      for (final audio in arriving.reversed) {
        audio.start();
      }
      try {
        final all = Future.wait([
          for (final audio in arriving) _waitFor(audio, audio.done),
        ]);
        if (cancelled == null) {
          await all;
        } else {
          all.ignore();
          final isCancelled = await Future.any([
            all.then((_) => false),
            cancelled.then((_) => true),
          ]);
          if (isCancelled) return null;
        }
      } finally {
        for (final subscription in progress) {
          unawaited(subscription.cancel());
        }
      }

      final files = <AyahAudio>[];
      for (final MapEntry(key: surah, value: verses) in ayahs.entries) {
        final there = await _repository.versesThere(
          reciterId,
          surah,
          mode: mode,
          ayahs: verses,
        );
        if (there.length < verses.length) {
          throw const FetchException(FetchBlock.failed);
        }
        files.addAll(there);
      }
      isDone = true;
      return files;
    } finally {
      for (final audio in arriving) {
        isDone ? audio.leave() : audio.cancel();
      }
    }
  }

  /// What comes with the download of [audio]. Someone waits for it: a
  /// connection that does not come back ends it.
  Future<T> _waitFor<T>(ArrivingAudio audio, Future<T> awaited) async {
    final stopped = Completer<T>();
    Timer? timer;
    void look(FetchBlock? block) {
      timer?.cancel();
      if (block == null || stopped.isCompleted) return;
      timer = Timer(
        block == FetchBlock.offline ? patience : Duration.zero,
        () => stopped.completeError(FetchException(block)),
      );
    }

    look(audio.block);
    final blocks = audio.blocks.listen(look);
    try {
      return await Future.any([awaited, stopped.future]);
    } finally {
      timer?.cancel();
      unawaited(blocks.cancel());
    }
  }

  /// What is heard of the reciter changed: the verse being heard starts again
  /// in the new way. What this way needs is fetched.
  Future<void> reload(
    Future<List<AyahAudio>> Function(String reciterId, int surahNumber)
    audiosOf,
  ) async {
    final current = _player.currentPlayingAudio;
    if (current == null) return;
    final session = _session;
    final isOneSurah =
        _player.isPlayingPlaylist &&
        (session != null || !_player.isPlayingRange);
    if (!isOn ||
        !isOneSurah ||
        session == null &&
            (await audiosOf(
              current.reciterId,
              current.surahNumber,
            )).isNotEmpty) {
      return _player.reloadFiles(audiosOf);
    }
    try {
      await playSurah(
        reciterId: current.reciterId,
        surahNumber: current.surahNumber,
        startAyah: current.verseNumber,
        ayahs: session?.ayahs,
        surahName: current.surahName,
        isPaused: _player.currentPlayerState == AudioPlayerState.paused,
      );
    } on FetchException catch (e) {
      _failures.add(e.block);
    }
  }

  /// The two voices put together were deleted by the phone while they were
  /// heard. They are made again, without any connection, and the verse starts
  /// again. Not twice in a row for the same verse: that could never end.
  Future<void> _makeAgain(String path) async {
    final current = _player.currentPlayingAudio;
    if (current == null) return;
    if (_madeAgain case (final former, final time)
        when former == path &&
            DateTime.now().difference(time) < const Duration(minutes: 1)) {
      return;
    }
    _madeAgain = (path, DateTime.now());
    try {
      if (_session case final session?) {
        await playSurah(
          reciterId: session.reciterId,
          surahNumber: session.surahNumber,
          startAyah: current.verseNumber,
          ayahs: session.ayahs,
          mode: current.mode,
          surahName: session.surahName,
          isPaused: !_player.nativePlaying,
        );
      } else {
        await _player.reloadFiles(
          (reciterId, surahNumber) => _repository.versesThere(
            reciterId,
            surahNumber,
            mode: current.mode,
          ),
        );
      }
    } catch (e) {
      log('$path not made again: $e');
    }
  }

  /// The verses that are on the phone, in the way they are heard.
  Future<List<AyahAudio>> versesThere(
    String reciterId,
    int surahNumber, {
    AudioMode? mode,
  }) => _repository.versesThere(reciterId, surahNumber, mode: mode);

  /// What the person answers while listening.
  Future<void> acceptMobileData() async {
    final audio = _session?.audio;
    await _repository.allowMobileData(true);
    audio?.answer(accepts: true);
  }

  void retry() => _session?.audio.retry();

  Future<void> dispose() async {
    _session?.end();
    _session = null;
    await _lostFiles.cancel();
  }

  void _follow(_Session session) {
    _session?.end();
    _session = session;
    final audio = session.audio;
    session.subscriptions.addAll([
      _player.currentAudio.listen((playing) {
        if (!_player.isArriving(session.ticket)) {
          _leave(session);
        } else if (playing?.verseNumber case final ayah?) {
          audio.heard(ayah);
        }
      }),
      _player.playerState.listen((_) => _tell(session)),
      audio.blocks.listen((_) => _tell(session)),
      audio.progress.listen((_) => _tell(session)),
      audio.arrivals.listen((verse) {
        session.given++;
        _player.verseArrived(
          session.ticket,
          verse.ayahNumber,
          path: verse.localPath,
          duration: verse.duration,
        );
        if (session.given == session.expected) _leave(session);
      }),
    ]);
    _tell(session);
  }

  void _tell(_Session session) {
    if (!identical(session, _session)) return;
    final block = session.audio.block;
    final status = ListeningStatus(
      reciterId: session.reciterId,
      surahNumber: session.surahNumber,
      isWaiting: _player.isWaitingForVerse,
      block: block,
      missingBytes: block == FetchBlock.mobileData
          ? session.audio.missingBytes
          : 0,
    );
    if (status != _status.value) _status.add(status);
  }

  void _leave(_Session session) {
    session.end();
    if (!identical(session, _session)) return;
    _session = null;
    _status.add(null);
  }

  Future<List<AyahAudio>> _wholeFiles(
    String reciterId,
    int surahNumber,
    AudioMode? mode,
    Set<int>? ayahs,
  ) async {
    Future<List<AyahAudio>> read() => _repository.versesThere(
      reciterId,
      surahNumber,
      mode: mode,
      ayahs: ayahs,
    );
    final files = await read();
    if (files.every((audio) => (audio.duration?.inMilliseconds ?? 0) > 0)) {
      return files;
    }
    try {
      await _audio.warmUpAyahDurations(reciterId, surahNumber);
      return await read();
    } catch (_) {
      return files; // The progress bar waits for the player's own durations.
    }
  }

  /// Completes once the player has it: its own future ends with the sound.
  Future<void> _playWhole(
    List<AyahAudio> files,
    String? surahName,
    int startAyah, {
    required bool isRange,
  }) async {
    final AyahAudio(:reciterId, :surahNumber) = files.first;
    final paths = [for (final audio in files) audio.localPath];
    final durations = [for (final audio in files) audio.duration];
    final start = files.indexWhere((audio) => audio.ayahNumber == startAyah);
    final started = Completer<void>();
    // The first value is what was heard until now.
    final following = _player.currentAudio.skip(1).listen((audio) {
      if (audio != null && !started.isCompleted) started.complete();
    });
    final playback = isRange
        ? _player.playAyahRange(
            segments: [
              AyahRangeSegment(
                surahNumber: surahNumber,
                firstAyahNumber: files.first.ayahNumber,
                filePaths: paths,
                ayahDurations: durations,
                surahName: surahName,
              ),
            ],
            reciterId: reciterId,
          )
        : _player.playSurahPlaylist(
            filePaths: paths,
            surahNumber: surahNumber,
            reciterId: reciterId,
            surahName: surahName,
            ayahDurations: durations,
            startIndex: start < 0 ? 0 : start,
          );
    playback.ignore();
    try {
      await Future.any([started.future, playback]);
    } finally {
      unawaited(following.cancel());
    }
  }
}

class _Session {
  _Session({
    required this.audio,
    required this.ticket,
    required this.reciterId,
    required this.surahNumber,
    required this.ayahs,
    required this.surahName,
    required this.expected,
  });

  final ArrivingAudio audio;
  final int ticket;
  final String reciterId;
  final int surahNumber;
  final Set<int>? ayahs;
  final String? surahName;
  final int expected;
  int given = 0;
  final List<StreamSubscription<Object?>> subscriptions = [];

  void end() {
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
    audio.leave();
  }
}
