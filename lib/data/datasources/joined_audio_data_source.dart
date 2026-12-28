import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/services/verse_completion.dart' show joinedFolder;
import '../../core/utils/mp3_sound.dart';
import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/ayah_audio.dart';

/// Puts the Wolof of Imam Sarr after each verse of another reciter: one file
/// per verse, with the same name as the recitation.
///
/// The bytes are simply put end to end: `docs/quiz/recitateurs/preparer.py`
/// gives all the archives one format, without headers, made for that. The files
/// of Quran Foundation, which we may not prepare, lose their headers here.
///
/// The files go to the temporary folder and are made again in a moment. Only
/// the last surahs heard are kept: all of them would take as much room as the
/// two archives together.
class JoinedAudioDataSource {
  static const String _statusFileName = 'files_v1.json';
  static const int _keptSurahs = 3;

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
  /// two archives apart from corrected ones.
  Future<List<AyahAudio>> joined(
    List<AyahAudio> recitation,
    List<AyahAudio> wolof, {
    required String version,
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
    final files = await _oneAtATime(() async {
      final files = await _joinAside(
        sources,
        folder,
        version,
        hasHeaders: isFoundationVoice(reciterId),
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
          duration: _sum(
            audio.duration,
            audio.ayahNumber == 0 || !files[index].hasWolof
                ? Duration.zero
                : wolofOf[audio.ayahNumber]!.duration,
          ),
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
  }) => Isolate.run(() => _join(sources, folder, version, hasHeaders));

  /// Runs in an isolate. A file already made from the same two is kept: the
  /// player may be reading it.
  static List<_Joined> _join(
    List<_Sources> sources,
    String folder,
    String version,
    bool hasHeaders,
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
        files.add((path: target.path, hasWolof: former.last == 1));
        continue;
      }
      var pieces = [for (final part in parts) part.readAsBytesSync()];
      if (hasHeaders) pieces = _soundOf(pieces, name);
      _writeWhole(target, pieces);
      final hasWolof = wolof != null && pieces.length == 2;
      status[name] = [
        ...entry,
        pieces.fold(0, (sum, piece) => sum + piece.length),
        hasWolof ? 1 : 0,
      ];
      files.add((path: target.path, hasWolof: hasWolof));
    }

    // Always written: its date is the last time the surah was heard.
    _writeWhole(statusFile, [
      utf8.encode(jsonEncode({'version': version, 'files': status})),
    ]);
    return files;
  }

  /// What can follow the recitation: the Wolof has no header, and must have
  /// its format. Otherwise the recitation is heard alone.
  static List<Uint8List> _soundOf(List<Uint8List> pieces, String name) {
    final Mp3Sound recitation;
    try {
      recitation = Mp3Sound.read(pieces.first);
    } on FormatException catch (e) {
      log('$name is heard as it is: $e');
      return [pieces.first];
    }
    if (pieces.length == 1) return [recitation.bytes];
    try {
      final wolof = Mp3Sound.read(pieces.last);
      if (wolof.format == recitation.format) {
        return [recitation.bytes, wolof.bytes];
      }
      log('$name is heard alone: ${recitation.format}, then ${wolof.format}');
    } on FormatException catch (e) {
      log('$name is heard alone: $e');
    }
    return [recitation.bytes];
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
typedef _Joined = ({String path, bool hasWolof});
