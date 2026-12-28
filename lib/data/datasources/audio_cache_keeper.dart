import 'dart:async';
import 'dart:convert';
import 'dart:developer' show log;
import 'dart:io';
import 'dart:isolate';
import 'dart:math' show max;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/verse_completion.dart';
import '../../domain/entities/audio_mode.dart';
import '../../domain/repositories/audio_cache_repository.dart';
import 'audio_local_data_source.dart';
import 'joined_audio_data_source.dart';
import 'surah_files_store.dart';
import 'wolof_only_audio_data_source.dart';

/// A surah the app may delete, and get again.
typedef _Kept = ({
  _Kind kind,
  String id,
  int surah,
  int bytes,
  DateTime lastUsed,
});

/// The first ones go first: they are made again without any connection.
enum _Kind { joined, wolofOnly, fetched }

/// Keeps the audio the app took by itself under a size, for the whole phone:
/// see `docs/quiz/PROPOSITION-ECOUTE-SANS-TELECHARGER.md`, contract 5. What
/// was heard the longest ago goes first.
class AudioCacheKeeper implements AudioCacheRepository {
  AudioCacheKeeper({
    required AudioLocalDataSource audio,
    required JoinedAudioDataSource joined,
    required WolofOnlyAudioDataSource wolofOnly,
    required SharedPreferences prefs,
    required bool Function(String? reciterId, int surah) isHeld,
    required bool Function(String archiveId, int surah) isComing,
    required int Function() comingBytes,
    required void Function(bool Function(String archiveId, int surah) isNeeded)
    stopComing,
    Future<Directory> Function() documents = getApplicationDocumentsDirectory,
    Future<Directory> Function() temporary = getTemporaryDirectory,
  }) : _audio = audio,
       _joined = joined,
       _wolofOnly = wolofOnly,
       _prefs = prefs,
       _isHeld = isHeld,
       _isComing = isComing,
       _comingBytes = comingBytes,
       _stopComing = stopComing,
       _documents = documents,
       _temporary = temporary;

  static const String limitKey = 'kept_audio_megabytes';
  static const int defaultLimit = 300;
  static const String _heardFileName = 'last_heard.json';

  final AudioLocalDataSource _audio;
  final JoinedAudioDataSource _joined;
  final WolofOnlyAudioDataSource _wolofOnly;
  final SharedPreferences _prefs;

  /// Whether the player has files of a surah, of any reciter without one.
  final bool Function(String? reciterId, int surah) _isHeld;

  /// Whether some verses of a surah are being downloaded.
  final bool Function(String archiveId, int surah) _isComing;

  /// What the downloads already started still have to write.
  final int Function() _comingBytes;

  /// Gives up the downloads that are not needed.
  final void Function(bool Function(String archiveId, int surah) isNeeded)
  _stopComing;
  final Future<Directory> Function() _documents;
  final Future<Directory> Function() _temporary;

  /// Surahs being opened: the player does not have them yet.
  final List<(String, int)> _opened = [];

  /// One work at a time.
  Future<void> _pending = Future.value();
  Map<String, int>? _heard;
  (String, int, AudioMode)? _noted;
  final List<StreamSubscription<Object?>> _following = [];

  @override
  int get limitMegabytes => _prefs.getInt(limitKey) ?? defaultLimit;

  @override
  Future<void> setLimitMegabytes(int megabytes) async {
    await _prefs.setInt(limitKey, megabytes);
    await makeRoom();
  }

  @override
  Future<int> usedBytes() => _oneAtATime(
    () async => (await _all()).fold<int>(0, (sum, kept) => sum + kept.bytes),
  );

  @override
  Future<void> clear() => _oneAtATime(() async {
    for (final kept in await _all()) {
      await _delete(kept);
    }
  });

  /// Writes when each surah was last heard. The player never waits for it:
  /// a date that is not written only makes the order less right.
  void follow({
    required Stream<VerseCompletedEvent> verses,
    required Stream<bool> isStopped,
  }) {
    _following.addAll([
      verses.listen((verse) {
        // Once for a whole listening, at the end of its first verse: the
        // surah being heard is not deleted anyway.
        final listening = (verse.reciterId, verse.surah, verse.mode);
        if (listening == _noted) return;
        _noted = listening;
        unawaited(_note(verse));
      }),
      isStopped.where((isStopped) => isStopped).listen((_) => _noted = null),
    ]);
  }

  Future<void> dispose() async {
    for (final subscription in _following) {
      await subscription.cancel();
    }
  }

  /// This surah is about to be heard: nothing of it is deleted until
  /// [release].
  void hold(List<String> archives, int surah) =>
      _opened.addAll([for (final id in archives) (id, surah)]);

  void release(List<String> archives, int surah) {
    for (final id in archives) {
      _opened.remove((id, surah));
    }
  }

  /// Before a surah comes: [missingBytes] are about to be written, and the
  /// files made from its voices, for all of it with [isWhole].
  Future<void> makeRoomFor({
    required String reciterId,
    required int surah,
    required AudioMode mode,
    required int missingBytes,
    required bool isWhole,
  }) => _makeRoom((all) {
    final kind = needsWolofArchive(reciterId, mode)
        ? _Kind.joined
        : mode == AudioMode.wolofOnly && reciterId == imamSarrId
        ? _Kind.wolofOnly
        : null;
    if (kind == null) return missingBytes;
    final archives = archivesFor(reciterId, mode);
    var (there, made) = (0, 0);
    if (isWhole) {
      for (final kept in all) {
        if (kept.surah != surah) continue;
        if (kept.kind == _Kind.fetched && archives.contains(kept.id)) {
          there += kept.bytes;
        } else if (kept.kind == kind && kept.id == reciterId) {
          made += kept.bytes;
        }
      }
    }
    return missingBytes + max(0, missingBytes + there - made);
  });

  Future<void> makeRoom() => _makeRoom((_) => 0);

  /// Never fails: listening goes on with less room.
  Future<void> _makeRoom(int Function(List<_Kept> all) bytesFor) =>
      _oneAtATime(() async {
        try {
          final all = await _all();
          final bytes = bytesFor(all);
          all.sort((a, b) {
            final isMade = a.kind != _Kind.fetched;
            if (isMade != (b.kind != _Kind.fetched)) return isMade ? -1 : 1;
            return a.lastUsed.compareTo(b.lastUsed);
          });
          var kept = all.fold<int>(0, (sum, kept) => sum + kept.bytes);
          bool fits() =>
              kept + bytes + _comingBytes() <= limitMegabytes * 1000 * 1000;
          Future<void> deleteUntilItFits() async {
            for (final surah in [...all]) {
              if (fits()) return;
              if (!await _delete(surah)) continue;
              all.remove(surah);
              kept -= surah.bytes;
            }
          }

          await deleteUntilItFits();
          if (fits()) return;
          // Surahs left one after the other are still coming: they would take
          // more room than allowed.
          _stopComing(isInUse);
          await deleteUntilItFits();
        } catch (e) {
          log('No room made: $e');
        }
      });

  /// Looked at again just before each deletion.
  bool _isNeeded(_Kept kept) =>
      isInUse(kept.id, kept.surah) ||
      kept.kind == _Kind.fetched && _isComing(kept.id, kept.surah);

  /// Whether files of a surah are being heard, or about to be.
  bool isInUse(String id, int surah) =>
      _opened.contains((id, surah)) ||
      // Another reciter may be heard with this Wolof.
      _isHeld(isWolofArchive(id) ? null : id, surah);

  Future<bool> _delete(_Kept kept) async {
    final _Kept(:kind, :id, :surah) = kept;
    bool isNeeded() => _isNeeded(kept);
    if (isNeeded()) return false;
    try {
      return switch (kind) {
        _Kind.joined => await _joined.delete(id, surah, unless: isNeeded),
        _Kind.wolofOnly => await _wolofOnly.delete(id, surah, unless: isNeeded),
        _Kind.fetched => await _audio.files.deleteFetched(
          id,
          surah,
          unless: isNeeded,
        ),
      };
    } on FileSystemException catch (e) {
      log('$id $surah not deleted: $e');
      return false;
    }
  }

  Future<List<_Kept>> _all() async {
    final heard = await _lastHeard();
    final temporary = (await _temporary()).path;
    final made = await _measureAside(temporary);
    DateTime lastUsed(String id, int surah, DateTime changed) {
      final time = heard[_key(id, surah)];
      if (time == null) return changed;
      final date = DateTime.fromMillisecondsSinceEpoch(time);
      // Verses fetched since then, for a reminder, are recent too.
      return date.isAfter(changed) ? date : changed;
    }

    return [
      for (final (:kind, :id, :surah, :bytes, :changed) in made)
        (
          kind: kind,
          id: id,
          surah: surah,
          bytes: bytes,
          lastUsed: lastUsed(id, surah, changed),
        ),
      for (final id in await _audio.archivesHere())
        for (final surah in await _audio.surahFolders(id))
          if (await _audio.files.fetchedAlone(id, surah)
              case (:final bytes, :final changed)?)
            (
              kind: _Kind.fetched,
              id: id,
              surah: surah,
              bytes: bytes,
              lastUsed: lastUsed(id, surah, changed),
            ),
    ];
  }

  static Future<List<_Made>> _measureAside(String temporary) =>
      Isolate.run(() => _measure(temporary));

  /// The surahs put together or cut, with the size of their files.
  static List<_Made> _measure(String temporary) => [
    for (final (kind, folder) in const [
      (_Kind.joined, joinedFolder),
      (_Kind.wolofOnly, wolofOnlyFolder),
    ])
      for (final reciter in _foldersOf(p.join(temporary, folder)))
        for (final surah in _foldersOf(reciter.path))
          if (int.tryParse(p.basename(surah.path)) case final number?)
            _measureFolder(kind, p.basename(reciter.path), number, surah),
  ];

  static _Made _measureFolder(
    _Kind kind,
    String id,
    int surah,
    Directory folder,
  ) {
    var bytes = 0;
    var changed = DateTime.fromMillisecondsSinceEpoch(0);
    for (final file in folder.listSync().whereType<File>()) {
      final stat = file.statSync();
      if (stat.type == FileSystemEntityType.notFound) continue;
      bytes += stat.size;
      if (stat.modified.isAfter(changed)) changed = stat.modified;
    }
    return (kind: kind, id: id, surah: surah, bytes: bytes, changed: changed);
  }

  static Iterable<Directory> _foldersOf(String path) {
    final folder = Directory(path);
    return folder.existsSync()
        ? folder.listSync().whereType<Directory>()
        : const [];
  }

  static String _key(String id, int surah) => '$id/$surah';

  /// Next to the surahs, and not in their manifests, which the downloads are
  /// writing.
  Future<File> _heardFile() async => File(
    p.join(
      (await _documents()).path,
      AudioLocalDataSource.folderName,
      _heardFileName,
    ),
  );

  Future<Map<String, int>> _lastHeard() async {
    if (_heard case final known?) return known;
    try {
      final json = jsonDecode(await (await _heardFile()).readAsString());
      return _heard = {
        for (final MapEntry(:key, :value) in (json as Map).entries)
          if (key is String && value is int) key: value,
      };
    } on FileSystemException {
      return _heard = {};
    } on FormatException {
      return _heard = {};
    } on TypeError {
      return _heard = {};
    }
  }

  Future<void> _note(VerseCompletedEvent verse) async {
    await _oneAtATime(() async {
      try {
        final heard = await _lastHeard();
        final now = DateTime.now().millisecondsSinceEpoch;
        for (final id in archivesFor(verse.reciterId, verse.mode)) {
          heard[_key(id, verse.surah)] = now;
        }
        final file = await _heardFile();
        await file.parent.create(recursive: true);
        await SurahFilesStore.writeWhole(file, utf8.encode(jsonEncode(heard)));
      } on FileSystemException catch (e) {
        log('Date of listening not written: $e');
      }
    });
    // Files may have been made without any download.
    await makeRoom();
  }

  Future<T> _oneAtATime<T>(Future<T> Function() work) {
    final result = _pending.then((_) => work());
    _pending = result.then<void>((_) {}, onError: (_) {});
    return result;
  }
}

typedef _Made = ({
  _Kind kind,
  String id,
  int surah,
  int bytes,
  DateTime changed,
});
