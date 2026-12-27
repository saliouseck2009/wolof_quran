import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/services/verse_completion.dart' show wolofOnlyFolder;
import '../../core/utils/mp3_cutter.dart';
import '../../domain/entities/ayah_audio.dart';

/// Makes, from the audio already on the phone, files that hold only the
/// translation in Wolof: one per verse, with the same name as the whole one.
///
/// They go to the temporary folder: the phone may delete them when it lacks
/// room, and they are made again in a moment. The cuts are written by
/// `docs/quiz/decoupe-wolof/exporter.py`.
class WolofOnlyAudioDataSource {
  static const Map<String, String> _cutsAssets = {
    'imamsarr': 'assets/audio/wolof_cuts_imamsarr.json',
  };
  static const int _cutsSchema = 1;

  static const String _statusFileName = 'files_v1.json';

  /// A cut is only right for the file that was measured. Another recording of
  /// the verse has another length.
  static const int _sameFileMs = 100;

  final Future<String> Function(String asset) _loadAsset;
  final Future<Directory> Function() _temporary;
  final Map<String, Future<_Cuts>> _cuts = {};

  /// The last work on each folder: two players may ask for the same surah.
  final Map<String, Future<void>> _pending = {};

  WolofOnlyAudioDataSource({
    Future<String> Function(String asset)? loadAsset,
    Future<Directory> Function() temporary = getTemporaryDirectory,
  }) : _loadAsset = loadAsset ?? rootBundle.loadString,
       _temporary = temporary;

  static bool hasCuts(String reciterId) => _cutsAssets.containsKey(reciterId);

  /// The verses of one surah in Wolof only, without its introduction, which
  /// begins in Arabic and has no cut.
  ///
  /// A verse whose file is not the one that was measured keeps its whole file:
  /// never a cut at the wrong place.
  Future<List<AyahAudio>> wolofOnly(List<AyahAudio> whole) async {
    final verses = [
      for (final audio in whole)
        if (audio.ayahNumber > 0) audio,
    ];
    if (verses.isEmpty || !hasCuts(verses.first.reciterId)) return whole;
    final AyahAudio(:reciterId, :surahNumber) = verses.first;
    final cuts = await _cutsOf(reciterId);
    final ofSurah = cuts.surahs['$surahNumber'] as List? ?? const [];
    final folder = await _folder(reciterId, surahNumber);

    final sources = [
      for (final audio in verses)
        (
          path: audio.localPath,
          cut: audio.ayahNumber <= ofSurah.length
              ? List<int>.from(ofSurah[audio.ayahNumber - 1] as List)
              : null,
        ),
    ];
    final version = cuts.version;
    final files = await _oneAtATime(
      folder,
      () => _prepareAside(sources, folder, version),
    );
    return [
      for (final (index, audio) in verses.indexed)
        AyahAudio(
          surahNumber: audio.surahNumber,
          ayahNumber: audio.ayahNumber,
          reciterId: audio.reciterId,
          localPath: files[index].path,
          duration: files[index].duration ?? audio.duration,
        ),
    ];
  }

  /// Returns false when nothing was deleted: [unless] it is needed now.
  Future<bool> delete(
    String reciterId,
    int surahNumber, {
    bool Function()? unless,
  }) async {
    final path = await _folder(reciterId, surahNumber);
    return _oneAtATime(path, () async {
      final folder = Directory(path);
      if (!folder.existsSync() || (unless?.call() ?? false)) return false;
      await folder.delete(recursive: true);
      return true;
    });
  }

  Future<String> _folder(String reciterId, int surahNumber) async => p.join(
    (await _temporary()).path,
    wolofOnlyFolder,
    reciterId,
    '$surahNumber'.padLeft(3, '0'),
  );

  Future<T> _oneAtATime<T>(String folder, Future<T> Function() work) {
    final result = (_pending[folder] ?? Future<void>.value()).then(
      (_) => work(),
    );
    final done = result.then<void>((_) {}, onError: (_) {});
    _pending[folder] = done;
    done.whenComplete(() {
      if (identical(_pending[folder], done)) _pending.remove(folder);
    });
    return result;
  }

  Future<_Cuts> _cutsOf(String reciterId) => _cuts[reciterId] ??= () async {
    try {
      final json =
          jsonDecode(await _loadAsset(_cutsAssets[reciterId]!))
              as Map<String, dynamic>;
      if (json['schema'] != _cutsSchema) {
        throw FormatException('Unknown schema of cuts: ${json['schema']}');
      }
      return (
        version: json['version'] as String,
        surahs: json['surahs'] as Map<String, dynamic>,
      );
    } catch (_) {
      _cuts.remove(reciterId);
      rethrow;
    }
  }();

  /// Apart from [wolofOnly], so that the isolate receives nothing else.
  static Future<List<_WolofFile>> _prepareAside(
    List<({List<int>? cut, String path})> sources,
    String folder,
    String version,
  ) => Isolate.run(() => _prepare(sources, folder, version));

  /// Runs in an isolate. Files already made are kept as they are: the player
  /// may be reading them.
  static List<_WolofFile> _prepare(
    List<({List<int>? cut, String path})> sources,
    String folder,
    String version,
  ) {
    Directory(folder).createSync(recursive: true);
    final statusFile = File(p.join(folder, _statusFileName));
    final known = _readStatus(statusFile, version);
    // A surah may be cut a few verses at a time, as they come.
    final status = {...known};
    final files = <_WolofFile>[];

    for (final (:path, :cut) in sources) {
      final source = File(path);
      final name = p.basename(path);
      final target = File(p.join(folder, name));
      final size = source.lengthSync();

      var entry = known[name];
      final upToDate =
          entry != null &&
          entry[0] == size &&
          (entry[1] == 0 ||
              (target.existsSync() && target.lengthSync() == entry[1]));
      if (!upToDate) entry = [size, ..._write(source, target, cut)];
      status[name] = entry;
      files.add((
        path: entry[1] == 0 ? path : target.path,
        duration: entry[2] == 0 ? null : Duration(microseconds: entry[2]),
      ));
    }

    final text = jsonEncode({'version': version, 'files': status});
    if (!statusFile.existsSync() || statusFile.readAsStringSync() != text) {
      _writeWhole(statusFile, utf8.encode(text));
    }
    return files;
  }

  /// The size and the duration of the new file. The size is 0 when the verse
  /// keeps its whole file; so is the duration when it is not known.
  static List<int> _write(File source, File target, List<int>? cut) {
    if (cut == null) return const [0, 0];
    final Mp3Cut wolof;
    try {
      final mp3 = Mp3Cutter(source.readAsBytesSync());
      if ((mp3.durationMs - cut.first).abs() > _sameFileMs) {
        return [0, mp3.durationMs * 1000];
      }
      wolof = mp3.cut([
        for (var i = 1; i < cut.length; i += 2)
          Mp3Passage(cut[i], i + 1 < cut.length ? cut[i + 1] : null),
      ]);
    } on FormatException {
      return const [0, 0];
    } on RangeError {
      return const [0, 0]; // a damaged file
    }
    _writeWhole(target, wolof.bytes);
    return [wolof.bytes.length, wolof.duration.inMicroseconds];
  }

  /// Under another name first, so that nobody reads half a file.
  static void _writeWhole(File target, List<int> bytes) {
    final part = File('${target.path}.part');
    try {
      part
        ..writeAsBytesSync(bytes)
        ..renameSync(target.path);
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
          if (value is List && value.length == 3) key: List<int>.from(value),
      };
    } on Exception {
      return const {};
    } on TypeError {
      return const {};
    }
  }
}

typedef _Cuts = ({Map<String, dynamic> surahs, String version});
typedef _WolofFile = ({Duration? duration, String path});
