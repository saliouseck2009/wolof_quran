import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/services/verse_completion.dart' show joinedFolder;
import '../../domain/entities/ayah_audio.dart';

/// Puts the Wolof of Imam Sarr after each verse of another reciter: one file
/// per verse, with the same name as the recitation.
///
/// The bytes are simply put end to end: `docs/quiz/recitateurs/preparer.py`
/// gives all the archives one format, without headers, made for that.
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
      final files = await _joinAside(sources, folder, version);
      await _makeRoom(folder);
      return files;
    });
    return [
      for (final (index, audio) in recitation.indexed)
        AyahAudio(
          surahNumber: surahNumber,
          ayahNumber: audio.ayahNumber,
          reciterId: reciterId,
          localPath: files[index],
          duration: _sum(
            audio.duration,
            audio.ayahNumber == 0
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
  static Future<List<String>> _joinAside(
    List<_Sources> sources,
    String folder,
    String version,
  ) => Isolate.run(() => _join(sources, folder, version));

  /// Runs in an isolate. A file already made from the same two is kept: the
  /// player may be reading it.
  static List<String> _join(
    List<_Sources> sources,
    String folder,
    String version,
  ) {
    Directory(folder).createSync(recursive: true);
    final statusFile = File(p.join(folder, _statusFileName));
    final known = _readStatus(statusFile, version);
    // A surah may be joined a few verses at a time, as they come.
    final status = {...known};
    final files = <String>[];

    for (final (:recitation, :wolof) in sources) {
      final name = p.basename(recitation);
      final target = File(p.join(folder, name));
      final parts = [File(recitation), if (wolof != null) File(wolof)];
      final sizes = [for (final part in parts) part.lengthSync()];
      final total = sizes.fold(0, (sum, size) => sum + size);
      // The same length says nothing: the bit rate is constant.
      final entry = [
        ...sizes,
        for (final part in parts)
          part.lastModifiedSync().millisecondsSinceEpoch,
      ];
      final upToDate =
          '${known[name]}' == '$entry' &&
          target.existsSync() &&
          target.lengthSync() == total;
      if (!upToDate) {
        _writeWhole(target, [for (final part in parts) part.readAsBytesSync()]);
      }
      status[name] = entry;
      files.add(target.path);
    }

    // Always written: its date is the last time the surah was heard.
    _writeWhole(statusFile, [
      utf8.encode(jsonEncode({'version': version, 'files': status})),
    ]);
    return files;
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
