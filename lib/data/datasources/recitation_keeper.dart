import 'dart:async';
import 'dart:developer' show log;
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/audio_mode.dart';
import '../../domain/repositories/kept_recitations_repository.dart';
import '../models/recitation_answer.dart';
import 'audio_catalog_data_source.dart';
import 'audio_local_data_source.dart';
import 'joined_audio_data_source.dart';
import 'recitation_service_data_source.dart';
import 'surah_files_store.dart';

/// Other files of Quran Foundation, which follow the same rules: those of the
/// quiz.
abstract interface class RecitationHolder {
  Future<bool> hasFiles();

  /// Deletes what [RecitationKeeper.isAllowed] no longer allows.
  Future<void> sweep();
}

/// Applies the terms of Quran Foundation to its files on the phone: see
/// `docs/quiz/PROPOSITION-QURAN-FOUNDATION.md`.
///
///  - What the person did not ask to keep goes seven days after it came.
///  - What they keep stays as long as our server says that it is still right.
///  - A verse or a voice that was taken away goes at once.
class RecitationKeeper implements KeptRecitationsRepository {
  RecitationKeeper({
    required AudioLocalDataSource audio,
    required JoinedAudioDataSource joined,
    required AudioCatalogDataSource catalog,
    required RecitationServiceDataSource service,
    required SharedPreferences prefs,
    required bool Function(String reciterId, int surah) isInUse,
    required Future<void> Function(String archiveId, int surah) removeDownload,
    required Future<void> Function(String archiveId, int surah) fetchAgain,
    required Future<String> Function() selectedReciter,
    DateTime Function() now = DateTime.now,
  }) : _audio = audio,
       _joined = joined,
       _catalog = catalog,
       _service = service,
       _prefs = prefs,
       _isInUse = isInUse,
       _removeDownload = removeDownload,
       _fetchAgain = fetchAgain,
       _selectedReciter = selectedReciter,
       _now = now;

  static const String keepKey = 'keep_listened_recitations';

  /// The quiz adds itself when its content is there.
  final List<RecitationHolder> _holders = [];

  /// How long a file may stay without anything else.
  static const Duration week = Duration(days: 7);

  /// A clock is often set right by a few minutes.
  static const Duration _clockError = Duration(hours: 1);

  /// How long « no internet » is believed. The contrary never is.
  static const Duration _offlineFor = Duration(minutes: 5);

  /// One test for all the surahs that are late together.
  static const Duration _lateFor = Duration(minutes: 1);

  final AudioLocalDataSource _audio;
  final JoinedAudioDataSource _joined;
  final AudioCatalogDataSource _catalog;
  final RecitationServiceDataSource _service;
  final SharedPreferences _prefs;

  /// Whether the player has files of a surah, or they are coming.
  final bool Function(String reciterId, int surah) _isInUse;

  /// From the list of the downloaded surahs.
  final Future<void> Function(String archiveId, int surah) _removeDownload;

  /// Fetches what a downloaded surah lost, when the network allows it.
  final Future<void> Function(String archiveId, int surah) _fetchAgain;
  final Future<String> Function() _selectedReciter;
  final DateTime Function() _now;

  Future<void> _pending = Future.value();
  final Map<String, DateTime> _offlineSince = {};
  final Map<String, DateTime> _lateSince = {};
  bool _hasLeftSome = false;

  @override
  bool? get keepsListened => _prefs.getBool(keepKey);

  @override
  Future<void> setKeepsListened(bool keeps) async {
    await _prefs.setBool(keepKey, keeps);
    if (!keeps) await sweep();
  }

  Future<void> add(RecitationHolder holder) async {
    _holders.add(holder);
    if (await holder.hasFiles()) await check();
  }

  /// When the app opens, or comes back to the screen.
  Future<void> check() async {
    var isConcerned =
        isFoundationVoice(await _selectedReciter()) ||
        (await _voicesHere()).isNotEmpty;
    for (final holder in _holders) {
      isConcerned = isConcerned || await holder.hasFiles();
    }
    if (!isConcerned) return;
    if (_service.isDue) await _service.ask();
    await sweep();
  }

  /// Goes through all their files. Those being heard wait: see [sweepLeft].
  Future<void> sweep() => _oneAtATime(() async {
    _hasLeftSome = false;
    for (final id in await _voicesHere()) {
      final here = await _audio.surahFolders(id);
      for (final surah in {...here, ...await _joined.surahsOf(id)}) {
        if (_isInUse(id, surah)) {
          _hasLeftSome = true;
          continue;
        }
        await _guarded(id, surah, () => _apply(id, surah));
        if (await _isIncompleteDownload(id, surah)) {
          unawaited(_guarded(id, surah, () => _fetchAgain(id, surah)));
        }
      }
    }
    for (final holder in _holders) {
      await holder.sweep();
    }
  });

  /// Whether a file that came at [arrived] may stay, and be heard. Asks the
  /// server when its time is over. [verseUrl] is used for a voice that the
  /// catalogue does not have.
  Future<bool> isAllowed(
    String id,
    DateTime arrived, {
    required bool isKept,
    required String verseUrl,
  }) async {
    if (await _isGone(id)) return false;
    if (_isRecent(arrived, _timeOf(id, isKept: isKept))) return true;
    return isKept && await _mayStay(id, verseUrl);
  }

  /// Once the player has left a surah.
  Future<void> sweepLeft() async {
    if (_hasLeftSome) await sweep();
  }

  /// A surah is about to be heard: nothing old is played, even without having
  /// opened the app for months.
  Future<void> beforePlaying(String reciterId, int surah) async {
    if (!isFoundationVoice(reciterId)) return;
    if (await _isFine(reciterId, surah)) return;
    await _oneAtATime(
      () => _guarded(reciterId, surah, () => _apply(reciterId, surah)),
    );
  }

  /// Whether a surah can be played as it is: nearly always, and nobody then
  /// waits for a [sweep] that is asking the server.
  Future<bool> _isFine(String id, int surah) async {
    if (await _isGone(id) || await _audio.isSourceChanged(id, surah)) {
      return false;
    }
    final manifest = await _audio.files.read(id, surah);
    if (manifest == null) return true;
    final isKept = _isKept(manifest);
    return isKept && _isAllowed(id) ||
        manifest.verses.values.every(
          (verse) => _isRecent(verse.arrived, _timeOf(id, isKept: isKept)),
        );
  }

  bool _isKept(SurahManifest manifest) =>
      manifest.keepFor.isNotEmpty || (keepsListened ?? false);

  /// The voices of Quran Foundation that have files on the phone.
  Future<Set<String>> _voicesHere() async => {
    for (final id in [
      ...await _audio.archivesHere(),
      ...await _joined.recitersHere(),
    ])
      if (isFoundationVoice(id)) id,
  };

  Future<bool> _isGone(String id) async =>
      _service.isRemoved(id) ||
      ((await _catalog.load()).byId(id)?.isWithdrawn ?? false);

  Future<void> _apply(String id, int surah) async {
    if (await _isGone(id)) return _erase(id, surah);
    var isChanged = await _audio.followSource(id, surah);

    final manifest = await _audio.files.read(id, surah);
    if (manifest == null) {
      // Files made from a surah that is no longer there.
      await _joined.delete(id, surah);
      return;
    }
    final isKept = _isKept(manifest);
    final time = _timeOf(id, isKept: isKept);
    if (manifest.verses.values.any(
      (verse) => !_isRecent(verse.arrived, time),
    )) {
      if (!isKept || !await _mayStay(id)) {
        if (await _isGone(id)) return _erase(id, surah);
        await _audio.files.deleteVerses(
          id,
          surah,
          (verse) => !_isRecent(verse.arrived, time),
          giveUp: true,
        );
        if (manifest.keepFor.isNotEmpty) await _forget(id, surah);
        isChanged = true;
      } else {
        // The server may have answered with something new.
        isChanged = await _audio.followSource(id, surah) || isChanged;
      }
    }
    if (isChanged) await _joined.delete(id, surah);
  }

  /// How long a file may stay without our server. For what the person keeps, it
  /// is what the server gave last: nearly a week, but the trial server says
  /// five minutes.
  Duration _timeOf(String id, {required bool isKept}) =>
      isKept ? _service.stateOf(id)?.keepFor ?? week : week;

  bool _isRecent(DateTime? arrived, Duration time) {
    if (arrived == null) return false;
    final age = _now().difference(arrived);
    return age > -_clockError && age < time;
  }

  /// Whether the last answer about a voice still covers it.
  bool _isAllowed(String id) {
    final state = _service.stateOf(id);
    return state != null && !state.isRemoved && !state.isOverAt(_now());
  }

  /// Whether the files the person keeps may stay after a week. Nothing is
  /// deleted for being late without asking just before: only a phone with
  /// internet can be late.
  Future<bool> _mayStay(String id, [String? otherVerseUrl]) async {
    if (_isAllowed(id)) return true;
    if (_isSince(_offlineSince[id], _offlineFor)) return true;
    if (_isSince(_lateSince[id], _lateFor)) return false;
    if (await _service.ask() && _isAllowed(id)) return true;
    if (_service.isRemoved(id)) return false;

    final verseUrl =
        (await _catalog.load()).byId(id)?.verseUrl ?? otherVerseUrl;
    if (verseUrl == null) return false;
    final address = foundationVerses(
      1,
      verseUrl: verseUrl,
      state: _service.stateOf(id),
    ).values.firstOrNull;
    if (address != null && await _service.isReachable(address)) {
      _lateSince[id] = _now();
      return false;
    }
    _offlineSince[id] = _now();
    return true;
  }

  bool _isSince(DateTime? time, Duration limit) {
    if (time == null) return false;
    final age = _now().difference(time);
    return !age.isNegative && age < limit;
  }

  Future<void> _erase(String id, int surah) async {
    await _audio.deleteSurahAudio(id, surah);
    await _forget(id, surah);
    await _joined.delete(id, surah);
  }

  /// The surah no longer counts as downloaded. Its Wolof, which is ours, only
  /// becomes one of those the app keeps by itself.
  Future<void> _forget(String id, int surah) async {
    await _audio.forgetDownload(id, surah);
    await _removeDownload(id, surah);
    if (await _audio.releaseWolof(id, surah, keepsFiles: true)) {
      await _removeDownload(wolofArchiveFor(id), surah);
    }
  }

  Future<bool> _isIncompleteDownload(String id, int surah) async {
    final manifest = await _audio.files.read(id, surah);
    return manifest != null &&
        manifest.keepFor.isNotEmpty &&
        !manifest.isComplete;
  }

  Future<void> _guarded(
    String id,
    int surah,
    Future<void> Function() work,
  ) async {
    try {
      await work();
    } on Exception catch (e) {
      // The next time: the other surahs do not wait for it.
      log('Files of $id $surah left as they are: $e');
      if (e is FileSystemException) _hasLeftSome = true;
    }
  }

  Future<T> _oneAtATime<T>(Future<T> Function() work) {
    final result = _pending.then((_) => work());
    _pending = result.then<void>((_) {}, onError: (_) {});
    return result;
  }
}
