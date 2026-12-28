import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/services/verse_completion.dart' show joinedFolder;
import '../../core/utils/mp3_joint.dart';
import '../../core/utils/mp3_sound.dart';
import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/ayah_audio.dart';

/// Puts the Wolof of Imam Sarr after each verse of another reciter: one file
/// per verse, with the same name as the recitation.
///
/// The bytes are simply put end to end: `docs/quiz/recitateurs/preparer.py`
/// gives all the archives one format, without headers, made for that. The files
/// of Quran Foundation, which we may not prepare, lose their headers here, and
/// those in stereo go through [Mp3Joint].
///
/// The files go to the temporary folder and are made again in a moment. Only
/// the last surahs heard are kept: all of them would take as much room as the
/// two archives together.
class JoinedAudioDataSource {
  static const String _statusFileName = 'files_v1.json';
  static const int _keptSurahs = 3;

  /// The only verses of a voice in stereo, Ash-Shuraym, that have half the
  /// samples of our Wolof (all 6,236 were looked at): the app holds theirs.
  static const Set<String> _spares = {
    '078-040.mp3',
    '091-014.mp3',
    '091-015.mp3',
  };

  final Future<Directory> Function() _temporary;

  /// Whether the player holds files of a surah, which must stay in place.
  final bool Function(String reciterId, int surahNumber)? _isInUse;

  /// One work at a time: two players may ask for the same surah, and making
  /// room must not touch a surah being made.
  Future<void> _pending = Future.value();

  JoinedAudioDataSource({
    Future<Directory> Function() temporary = getTemporaryDirectory,
    bool Function(String reciterId, int surahNumber)? isInUse,
  }) : _temporary = temporary,
       _isInUse = isInUse;

  /// The verses of [recitation], each followed by the same one of [wolof]. An
  /// introduction, which has no Wolof, stays as it is. [version] tells the
  /// two archives apart from corrected ones. For [wolofGain], see [Mp3Joint].
  Future<List<AyahAudio>> joined(
    List<AyahAudio> recitation,
    List<AyahAudio> wolof, {
    required String version,
    int wolofGain = 0,
  }) async {
    if (recitation.isEmpty) return recitation;
    final AyahAudio(:reciterId, :surahNumber) = recitation.first;
    final wolofOf = {for (final audio in wolof) audio.ayahNumber: audio};
    final sources = [
      for (final audio in recitation)
        (
          recitation: audio.localPath,
          wolof: audio.ayahNumber == 0
              ? null
              : wolofOf[audio.ayahNumber]?.localPath ??
                    (throw FileSystemException(
                      'No Wolof for $surahNumber:${audio.ayahNumber}',
                    )),
        ),
    ];
    final folder = p.join(
      (await _temporary()).path,
      joinedFolder,
      reciterId,
      '$surahNumber'.padLeft(3, '0'),
    );
    final spares = <String, Uint8List>{};
    for (final (:recitation, :wolof) in sources) {
      final name = p.basename(recitation);
      if (wolof == null || !_spares.contains(name)) continue;
      if (!isFoundationVoice(reciterId)) break;
      final asset = await rootBundle.load('assets/audio/wolof-22k-$name');
      spares[name] = Uint8List.sublistView(asset);
    }
    final files = await _oneAtATime(() async {
      final files = await _joinAside(
        sources,
        folder,
        // The files made before this voice had its own volume are made again.
        wolofGain == 0 ? version : '$version/$wolofGain',
        hasHeaders: isFoundationVoice(reciterId),
        wolofGain: wolofGain,
        spares: spares,
      );
      await _makeRoom(folder);
      return files;
    });
    return [
      for (final (index, audio) in recitation.indexed)
        AyahAudio(
          surahNumber: surahNumber,
          ayahNumber: audio.ayahNumber,
          reciterId: reciterId,
          localPath: files[index].path,
          duration: _sum(audio.duration, switch (files[index].wolof) {
            _Wolof.none => Duration.zero,
            _Wolof.next => wolofOf[audio.ayahNumber]!.duration,
            _Wolof.afterRest => _sum(
              Mp3Joint.rest,
              wolofOf[audio.ayahNumber]!.duration,
            ),
          }),
        ),
    ];
  }

  static Duration? _sum(Duration? a, Duration? b) =>
      a == null || b == null ? null : a + b;

  /// Returns false when nothing was deleted: [unless] it is needed now.
  Future<bool> delete(
    String reciterId,
    int surahNumber, {
    bool Function()? unless,
  }) async {
    final folder = Directory(
      p.join(
        (await _temporary()).path,
        joinedFolder,
        reciterId,
        '$surahNumber'.padLeft(3, '0'),
      ),
    );
    return _oneAtATime(() async {
      if (!folder.existsSync() || (unless?.call() ?? false)) return false;
      await folder.delete(recursive: true);
      return true;
    });
  }

  /// The reciters who have such files.
  Future<List<String>> recitersHere() async =>
      _foldersIn(Directory(p.join((await _temporary()).path, joinedFolder)));

  /// The surahs of a reciter that have some.
  Future<List<int>> surahsOf(String reciterId) async => [
    for (final name in _foldersIn(
      Directory(p.join((await _temporary()).path, joinedFolder, reciterId)),
    ))
      ?int.tryParse(name),
  ];

  static List<String> _foldersIn(Directory directory) => [
    if (directory.existsSync())
      for (final folder in directory.listSync().whereType<Directory>())
        p.basename(folder.path),
  ];

  Future<T> _oneAtATime<T>(Future<T> Function() work) {
    final result = _pending.then((_) => work());
    _pending = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Deletes the surahs heard before the last ones. A failure only takes room.
  Future<void> _makeRoom(String justMade) async {
    try {
      final root = Directory(p.join((await _temporary()).path, joinedFolder));
      final surahs = <(Directory, DateTime)>[
        for (final reciter in root.listSync().whereType<Directory>())
          for (final surah in reciter.listSync().whereType<Directory>())
            if (surah.path != justMade)
              (
                surah,
                File(p.join(surah.path, _statusFileName)).lastModifiedSync(),
              ),
      ]..sort((a, b) => b.$2.compareTo(a.$2));
      for (final (surah, _) in surahs.skip(_keptSurahs - 1)) {
        final number = int.tryParse(p.basename(surah.path)) ?? 0;
        final reciterId = p.basename(surah.parent.path);
        if (_isInUse?.call(reciterId, number) ?? false) continue;
        await surah.delete(recursive: true);
      }
    } on FileSystemException catch (e) {
      log('Joined audio: old files not deleted: $e');
    }
  }

  /// Apart from [joined], so that the isolate receives nothing else.
  static Future<List<_Joined>> _joinAside(
    List<_Sources> sources,
    String folder,
    String version, {
    required bool hasHeaders,
    required int wolofGain,
    required Map<String, Uint8List> spares,
  }) => Isolate.run(
    () => _join(sources, folder, version, hasHeaders, wolofGain, spares),
  );

  /// Runs in an isolate. A file already made from the same two is kept: the
  /// player may be reading it.
  static List<_Joined> _join(
    List<_Sources> sources,
    String folder,
    String version,
    bool hasHeaders,
    int wolofGain,
    Map<String, Uint8List> spares,
  ) {
    Directory(folder).createSync(recursive: true);
    final statusFile = File(p.join(folder, _statusFileName));
    final known = _readStatus(statusFile, version);
    // A surah may be joined a few verses at a time, as they come.
    final status = {...known};
    final files = <_Joined>[];

    for (final (:recitation, :wolof) in sources) {
      final name = p.basename(recitation);
      final target = File(p.join(folder, name));
      final parts = [File(recitation), if (wolof != null) File(wolof)];
      final sizes = [for (final part in parts) part.lengthSync()];
      // The same length says nothing: the bit rate is constant.
      final entry = [
        ...sizes,
        for (final part in parts)
          part.lastModifiedSync().millisecondsSinceEpoch,
      ];
      final former = known[name];
      final isUpToDate =
          former != null &&
          former.length == entry.length + 2 &&
          '${former.sublist(0, entry.length)}' == '$entry' &&
          target.existsSync() &&
          target.lengthSync() == former[entry.length];
      if (isUpToDate) {
        files.add((path: target.path, wolof: _Wolof.values[former.last]));
        continue;
      }
      var pieces = [for (final part in parts) part.readAsBytesSync()];
      var heard = wolof == null ? _Wolof.none : _Wolof.next;
      if (hasHeaders) {
        (pieces, heard) = _soundOf(pieces, name, wolofGain, spares[name]);
      }
      _writeWhole(target, pieces);
      status[name] = [
        ...entry,
        pieces.fold(0, (sum, piece) => sum + piece.length),
        heard.index,
      ];
      files.add((path: target.path, wolof: heard));
    }

    // Always written: its date is the last time the surah was heard.
    _writeWhole(statusFile, [
      utf8.encode(jsonEncode({'version': version, 'files': status})),
    ]);
    return files;
  }

  /// The recitation and what can follow it: a Wolof of its format, or one that
  /// takes it. Otherwise it is heard alone.
  static (List<Uint8List>, _Wolof) _soundOf(
    List<Uint8List> pieces,
    String name,
    int wolofGain,
    Uint8List? spare,
  ) {
    final Mp3Sound recitation;
    try {
      recitation = Mp3Sound.read(pieces.first);
    } on FormatException catch (e) {
      log('$name is heard as it is: $e');
      return ([pieces.first], _Wolof.none);
    }
    // Without its header, a sound whose bit rate changes has a wrong length.
    final alone = (
      [recitation.format.kbps == null ? pieces.first : recitation.bytes],
      _Wolof.none,
    );
    if (pieces.length == 1) return alone;
    try {
      final wolof = Mp3Sound.read(pieces.last);
      if (wolof.format == recitation.format && wolof.format.kbps != null) {
        return ([recitation.bytes, wolof.bytes], _Wolof.next);
      }
      if (Mp3Joint.canJoin(recitation, wolof)) {
        final joined = Mp3Joint.join(recitation, wolof, gain: wolofGain);
        return ([joined], _Wolof.afterRest);
      }
      if (spare != null && Mp3Sound.read(spare).format == recitation.format) {
        return ([recitation.bytes, spare], _Wolof.afterRest);
      }
      log('$name is heard alone: ${recitation.format}, then ${wolof.format}');
    } on FormatException catch (e) {
      log('$name is heard alone: $e');
    }
    return alone;
  }

  /// Under another name first, so that nobody reads half a file.
  static void _writeWhole(File target, List<List<int>> pieces) {
    final part = File('${target.path}.part');
    try {
      final output = part.openSync(mode: FileMode.write);
      try {
        pieces.forEach(output.writeFromSync);
      } finally {
        output.closeSync();
      }
      part.renameSync(target.path);
    } catch (_) {
      if (part.existsSync()) part.deleteSync();
      rethrow;
    }
  }

  static Map<String, List<int>> _readStatus(File file, String version) {
    try {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      if (json['version'] != version) return const {};
      return {
        for (final MapEntry(:key, :value)
            in (json['files'] as Map<String, dynamic>).entries)
          if (value is List) key: List<int>.from(value),
      };
    } on Exception {
      return const {};
    } on TypeError {
      return const {};
    }
  }
}

typedef _Sources = ({String recitation, String? wolof});
typedef _Joined = ({String path, _Wolof wolof});

/// Its index is written in the status of the files.
enum _Wolof { none, next, afterRest }
