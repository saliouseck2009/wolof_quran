import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart' show getCrc32;
import 'package:dio/dio.dart';
import 'package:quran/quran.dart' as quran;

import '../../core/utils/mp3_sound.dart';
import '../models/audio_catalog_json.dart' show verseAddress;

/// One verse inside a zip: its bytes go from [offset] to [end], header
/// included. Or a file of its own, at [url], whose content may not be known
/// before it comes: then [crc] is null, and the sizes are estimates.
class ArchivedVerse {
  const ArchivedVerse({
    required this.ayah,
    required this.offset,
    required this.end,
    required this.method,
    required this.crc,
    required this.packedBytes,
    required this.bytes,
    this.url,
  });

  /// 0 for the introduction.
  final int ayah;
  final int offset;
  final int end;
  final int method;
  final int? crc;

  /// What it takes to download, and to keep.
  final int packedBytes;
  final int bytes;
  final String? url;
}

/// The table of contents of the zip of a surah, or its list of files.
class ArchiveIndex {
  const ArchiveIndex({
    required this.url,
    required this.totalBytes,
    required this.fingerprint,
    required this.verses,
    this.file,
  });

  final String url;
  final int totalBytes;

  /// The same for two archives with the same content.
  final String fingerprint;

  /// By verse number, in order.
  final Map<int, ArchivedVerse> verses;

  /// The whole archive on the phone, when its site cannot give one verse.
  final File? file;
}

/// The site does not give parts of a file, or the zip is of a kind the app
/// does not read piece by piece: the whole archive must be downloaded.
class PartsNotServed implements Exception {
  const PartsNotServed(this.totalBytes);

  /// Null when the site does not say.
  final int? totalBytes;

  @override
  String toString() => 'PartsNotServed: the archive only comes whole';
}

/// The archive is no longer the one whose contents were read.
class ArchiveChanged implements Exception {
  const ArchiveChanged();
}

class ArchiveNotFound implements Exception {
  const ArchiveNotFound(this.url);
  final String url;

  @override
  String toString() => 'ArchiveNotFound: $url';
}

/// What came is not the verse that was asked for.
class DamagedVerse implements Exception {
  const DamagedVerse(this.ayah, this.reason);
  final int ayah;
  final String reason;

  @override
  String toString() => 'DamagedVerse: $ayah, $reason';
}

/// Reads verses one by one in the zip of a surah, without downloading the
/// others: a zip ends with a table that says where each file is, and the site
/// gives the bytes asked for.
class VerseArchiveDataSource {
  VerseArchiveDataSource(this._dio);

  final Dio _dio;

  /// Where an address leads. The links of GitHub expire: they are asked for
  /// again when they stop working.
  final Map<String, String> _resolved = {};

  /// The end of a zip: its last record, and the longest comment it may have.
  static const int _tailBytes = 65557;
  static const int maxArchiveBytes = 300 * 1000 * 1000;
  static const int maxVerseBytes = 16 * 1000 * 1000;
  static const int _maxListBytes = 1000 * 1000;

  /// What may lie between two verses read in one go.
  static const int maxGapBytes = 32 * 1024;

  static const Duration _silence = Duration(seconds: 20);

  /// [knownBytes], from the catalogue, saves one request.
  Future<ArchiveIndex> open(
    String url,
    int surah, {
    int? knownBytes,
    CancelToken? cancelToken,
  }) async {
    var (total, tail) = (0, Uint8List(0));
    if (knownBytes != null && knownBytes > 0) {
      try {
        (total, tail) = await _part(
          url,
          max(0, knownBytes - _tailBytes),
          knownBytes - 1,
          cancelToken,
        );
      } on RangeError {
        total = 0; // Smaller than the catalogue says.
      }
    }
    if (total == 0 || total != knownBytes) {
      (total, _) = await _part(url, 0, 0, cancelToken);
      if (total > maxArchiveBytes) throw PartsNotServed(total);
      (total, tail) = await _part(
        url,
        max(0, total - _tailBytes),
        total - 1,
        cancelToken,
      );
    }

    final directory = _directoryOf(tail, total);
    if (directory == null) throw PartsNotServed(total);
    final (:start, :length) = directory;
    final tailStart = total - tail.length;
    final table = start >= tailStart
        ? Uint8List.sublistView(
            tail,
            start - tailStart,
            start - tailStart + length,
          )
        : (await _part(url, start, start + length - 1, cancelToken)).$2;
    return _index(url, total, start, table, surah) ??
        (throw PartsNotServed(total));
  }

  /// The list of the files of a surah, for a voice that has one per verse. It
  /// was made while the voice was checked: a file that changed since then on
  /// its platform is refused.
  ///
  /// `{"verses": {"1": {"bytes": 24000, "crc": 123456789, "ms": 3000}, …}}`,
  /// with every verse, and 0 for an introduction.
  Future<ArchiveIndex> openList(
    String url,
    String verseUrl,
    int surah, {
    CancelToken? cancelToken,
  }) async {
    final (list, _) = await _whole(url, _maxListBytes, cancelToken);
    final json = jsonDecode(utf8.decode(list));
    final verses = json is Map ? json['verses'] : null;
    final found = <int, ArchivedVerse>{};
    var total = 0;
    for (var ayah = 0; ayah <= quran.getVerseCount(surah); ayah++) {
      switch (verses is Map ? verses['$ayah'] : null) {
        case {
              'bytes': final int bytes,
              'crc': final int crc,
              'ms': final int ms,
            }
            when bytes > 0 && bytes <= maxVerseBytes && ms > 0:
          found[ayah] = ArchivedVerse(
            ayah: ayah,
            url: verseAddress(verseUrl, surah, ayah),
            offset: total,
            end: total += bytes,
            method: _stored,
            crc: crc,
            packedBytes: bytes,
            bytes: bytes,
          );
        case null when ayah == 0:
          break;
        default:
          throw FormatException('No verse $ayah in the list of surah $surah');
      }
    }
    return ArchiveIndex(
      url: url,
      totalBytes: total,
      fingerprint: 'files-${getCrc32(list).toRadixString(16)}',
      verses: found,
    );
  }

  /// The verses of a voice whose files are only known by their addresses:
  /// those of Quran Foundation. Nothing is asked for. [surahBytes] is shared
  /// between the verses by the length of their text.
  static ArchiveIndex ofAddresses(
    Map<int, String> addresses,
    int surah, {
    int? surahBytes,
  }) {
    final letters = {
      for (final ayah in addresses.keys)
        ayah: ayah == 0
            ? quran.getVerse(1, 1).length
            : quran.getVerse(surah, ayah).length,
    };
    final all = letters.values.fold(0, (sum, length) => sum + length);
    // About what a letter takes at 64 kbit/s, when the size is unknown.
    final total = surahBytes ?? all * 1700;
    final verses = <int, ArchivedVerse>{};
    var at = 0;
    for (final MapEntry(key: ayah, value: url) in addresses.entries) {
      final bytes = max(1, total * letters[ayah]! ~/ all);
      verses[ayah] = ArchivedVerse(
        ayah: ayah,
        url: url,
        offset: at,
        end: at += bytes,
        method: _stored,
        crc: null,
        packedBytes: bytes,
        bytes: bytes,
      );
    }
    final list = utf8.encode(addresses.entries.join());
    return ArchiveIndex(
      url: addresses.values.firstOrNull ?? '',
      totalBytes: total,
      fingerprint: 'addresses-${getCrc32(list).toRadixString(16)}',
      verses: verses,
    );
  }

  /// A file, all at once, and the length its site gave.
  Future<(Uint8List, int?)> _whole(
    String url,
    int maxBytes,
    CancelToken? cancelToken,
  ) async {
    final response = await _dio.get<ResponseBody>(
      url,
      cancelToken: cancelToken,
      options: Options(
        responseType: ResponseType.stream,
        receiveTimeout: _silence,
        validateStatus: (_) => true,
      ),
    );
    final status = response.statusCode;
    if (status != HttpStatus.ok) {
      unawaited(_drop(response));
      throw status == HttpStatus.notFound || status == HttpStatus.gone
          ? ArchiveNotFound(url)
          : HttpException('Status $status for $url');
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response.data!.stream) {
      builder.add(chunk);
      if (builder.length > maxBytes) {
        throw FormatException('More than $maxBytes bytes in $url');
      }
    }
    final length = response.headers.value(HttpHeaders.contentLengthHeader);
    return (builder.takeBytes(), int.tryParse(length ?? ''));
  }

  /// The table of contents of an archive downloaded whole.
  static Future<ArchiveIndex> openFile(File file, String url, int surah) async {
    final total = await file.length();
    final input = await file.open();
    try {
      Future<Uint8List> read(int start, int length) async {
        await input.setPosition(start);
        return input.read(length);
      }

      final tailStart = max(0, total - _tailBytes);
      final directory = _directoryOf(
        await read(tailStart, total - tailStart),
        total,
      );
      final index = directory == null
          ? null
          : _index(
              url,
              total,
              directory.start,
              await read(directory.start, directory.length),
              surah,
              file: file,
            );
      return index ??
          (throw FormatException('The archive of surah $surah is unreadable'));
    } finally {
      await input.close();
    }
  }

  Future<void> downloadWhole(
    String url,
    File target, {
    CancelToken? cancelToken,
    void Function(int received)? onReceived,
  }) => _guarded(
    () => _dio.download(
      url,
      target.path,
      cancelToken: cancelToken,
      onReceiveProgress: (received, _) {
        if (received > maxArchiveBytes) cancelToken?.cancel();
        onReceived?.call(received);
      },
      options: Options(receiveTimeout: _silence),
    ),
    url,
  );

  /// The verses of [run], one after the other as they come. They must follow
  /// each other in the archive: see [runFrom].
  Stream<(ArchivedVerse, Uint8List)> read(
    ArchiveIndex index,
    List<ArchivedVerse> run, {
    CancelToken? cancelToken,
  }) async* {
    if (run.first.url != null) {
      for (final verse in run) {
        final isKnown = verse.crc != null;
        final Uint8List bytes;
        final int? announced;
        try {
          (bytes, announced) = await _whole(
            verse.url!,
            isKnown ? verse.bytes : maxVerseBytes,
            cancelToken,
          );
        } on FormatException {
          throw DamagedVerse(verse.ayah, 'longer than announced');
        }
        if (isKnown) {
          _check(verse, bytes);
        } else {
          _checkUnknown(verse, bytes, announced);
        }
        yield (verse, bytes);
      }
      return;
    }
    if (index.file case final file?) {
      final input = await file.open();
      try {
        for (final verse in run) {
          await input.setPosition(verse.offset);
          final raw = await input.read(verse.end - verse.offset);
          yield (verse, await _unpack(verse, raw));
        }
      } finally {
        await input.close();
      }
      return;
    }

    final start = run.first.offset;
    final response = await _request(
      index.url,
      start,
      run.last.end - 1,
      cancelToken,
    );
    if (_totalOf(response) != index.totalBytes) {
      unawaited(_drop(response));
      throw const ArchiveChanged();
    }

    // Bytes that came and are not used yet; the first is at [position].
    final pending = BytesBuilder(copy: false);
    var position = start;
    var next = 0;
    await for (final chunk in response.data!.stream) {
      pending.add(chunk);
      while (next < run.length && position + pending.length >= run[next].end) {
        final bytes = pending.takeBytes();
        final verse = run[next++];
        final from = verse.offset - position;
        final to = verse.end - position;
        // Before the wait below: the rest belongs to the next verses.
        pending.add(Uint8List.fromList(Uint8List.sublistView(bytes, to)));
        position = verse.end;
        yield (
          verse,
          await _unpack(verse, Uint8List.sublistView(bytes, from, to)),
        );
      }
      if (next == run.length) return;
    }
    throw const HttpException('The connection ended before the verse');
  }

  /// [first] and those of [following] that can be read in the same go.
  static List<ArchivedVerse> runFrom(
    ArchivedVerse first,
    Iterable<ArchivedVerse> following,
  ) {
    final run = [first];
    if (first.url != null) return run;
    for (final verse in following) {
      final gap = verse.offset - run.last.end;
      if (gap < 0 || gap > maxGapBytes) break;
      run.add(verse);
    }
    return run;
  }

  Future<(int, Uint8List)> _part(
    String url,
    int start,
    int end,
    CancelToken? cancelToken,
  ) async {
    final response = await _request(url, start, end, cancelToken);
    final total = _totalOf(response);
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response.data!.stream) {
      builder.add(chunk);
      if (builder.length > end - start + 1) break;
    }
    if (builder.length != min(end + 1, total) - start) {
      throw const HttpException('The connection ended too early');
    }
    return (total, builder.takeBytes());
  }

  /// Only answers with the bytes from [start] to [end].
  Future<Response<ResponseBody>> _request(
    String url,
    int start,
    int end,
    CancelToken? cancelToken,
  ) async {
    Future<Response<ResponseBody>> get(String address) =>
        _dio.get<ResponseBody>(
          address,
          cancelToken: cancelToken,
          options: Options(
            responseType: ResponseType.stream,
            headers: {HttpHeaders.rangeHeader: 'bytes=$start-$end'},
            receiveTimeout: _silence,
            validateStatus: (_) => true,
          ),
        );

    final known = _resolved[url];
    var response = await get(known ?? url);
    if (known != null &&
        response.statusCode != HttpStatus.partialContent &&
        response.statusCode != HttpStatus.ok) {
      _resolved.remove(url);
      unawaited(_drop(response));
      response = await get(url);
    }

    switch (response.statusCode) {
      case HttpStatus.partialContent:
        final range = response.headers.value(HttpHeaders.contentRangeHeader);
        if (range == null || !range.startsWith('bytes $start-')) {
          unawaited(_drop(response));
          throw const PartsNotServed(null);
        }
        if (response.isRedirect || '${response.realUri}' != url) {
          // The address of a redirection may be relative.
          _resolved[url] = '${Uri.parse(url).resolveUri(response.realUri)}';
        }
        return response;
      case HttpStatus.ok:
        // The whole archive: stopped before it costs anything.
        final total = int.tryParse(
          response.headers.value(HttpHeaders.contentLengthHeader) ?? '',
        );
        unawaited(_drop(response));
        throw PartsNotServed(total);
      case HttpStatus.requestedRangeNotSatisfiable:
        unawaited(_drop(response));
        throw RangeError('No bytes $start-$end in $url');
      case HttpStatus.notFound || HttpStatus.gone:
        unawaited(_drop(response));
        throw ArchiveNotFound(url);
      case final status:
        unawaited(_drop(response));
        throw HttpException('Status $status for $url');
    }
  }

  Future<void> _guarded(Future<void> Function() work, String url) async {
    try {
      await work();
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == HttpStatus.notFound || status == HttpStatus.gone) {
        throw ArchiveNotFound(url);
      }
      rethrow;
    }
  }

  static Future<void> _drop(Response<ResponseBody> response) async {
    try {
      await response.data?.stream.listen((_) {}, onError: (_) {}).cancel();
    } catch (_) {
      // Nothing more is read from it either way.
    }
  }

  static int _totalOf(Response<ResponseBody> response) {
    final range = response.headers.value(HttpHeaders.contentRangeHeader) ?? '';
    return int.tryParse(range.split('/').last) ??
        (throw const PartsNotServed(null));
  }

  // ── The zip format ───────────────────────────────────────────────────────

  static const int _endSignature = 0x06054b50;
  static const int _entrySignature = 0x02014b50;
  static const int _fileSignature = 0x04034b50;
  static const int _stored = 0;
  static const int _deflated = 8;

  /// Null for what is not a zip, or one the app does not read (zip64).
  static ({int start, int length})? _directoryOf(Uint8List tail, int total) {
    final data = ByteData.sublistView(tail);
    for (var i = tail.length - 22; i >= 0; i--) {
      if (data.getUint32(i, Endian.little) != _endSignature) continue;
      final length = data.getUint32(i + 12, Endian.little);
      final start = data.getUint32(i + 16, Endian.little);
      final end = total - tail.length + i;
      return length > 0 && start + length <= end
          ? (start: start, length: length)
          : null;
    }
    return null;
  }

  static ArchiveIndex? _index(
    String url,
    int total,
    int directoryStart,
    Uint8List table,
    int surah, {
    File? file,
  }) {
    final data = ByteData.sublistView(table);
    final verseCount = quran.getVerseCount(surah);
    final offsets = <int>[];
    final found = <int, ArchivedVerse>{};
    var at = 0;
    while (at + 46 <= table.length) {
      if (data.getUint32(at, Endian.little) != _entrySignature) return null;
      final flags = data.getUint16(at + 8, Endian.little);
      final method = data.getUint16(at + 10, Endian.little);
      final crc = data.getUint32(at + 16, Endian.little);
      final packed = data.getUint32(at + 20, Endian.little);
      final size = data.getUint32(at + 24, Endian.little);
      final nameLength = data.getUint16(at + 28, Endian.little);
      final offset = data.getUint32(at + 42, Endian.little);
      final next =
          at +
          46 +
          nameLength +
          data.getUint16(at + 30, Endian.little) +
          data.getUint16(at + 32, Endian.little);
      if (next > table.length || offset >= directoryStart) return null;
      offsets.add(offset);
      final ayah = _ayahOf(
        String.fromCharCodes(table, at + 46, at + 46 + nameLength),
        surah,
      );
      at = next;
      if (ayah == null || ayah > verseCount) continue;
      if (flags & 1 != 0 ||
          (method != _stored && method != _deflated) ||
          packed > maxVerseBytes ||
          size > maxVerseBytes) {
        return null;
      }
      found[ayah] ??= ArchivedVerse(
        ayah: ayah,
        offset: offset,
        end: 0,
        method: method,
        crc: crc,
        packedBytes: packed,
        bytes: size,
      );
    }
    if (found.keys.every((ayah) => ayah == 0)) return null;

    offsets.sort();
    final ends = {
      for (final (i, offset) in offsets.indexed)
        offset: i + 1 < offsets.length ? offsets[i + 1] : directoryStart,
    };
    return ArchiveIndex(
      url: url,
      totalBytes: total,
      fingerprint: '$total-${getCrc32(table).toRadixString(16)}',
      file: file,
      verses: {
        for (final ayah in found.keys.toList()..sort())
          ayah: ArchivedVerse(
            ayah: ayah,
            offset: found[ayah]!.offset,
            end: ends[found[ayah]!.offset]!,
            method: found[ayah]!.method,
            crc: found[ayah]!.crc,
            packedBytes: found[ayah]!.packedBytes,
            bytes: found[ayah]!.bytes,
          ),
      },
    );
  }

  /// `folder/002-255.mp3` gives 255. The name is only read for its number: it
  /// never names a file of the phone.
  static int? _ayahOf(String path, int surah) {
    if (path.contains('__MACOSX')) return null;
    final name = RegExp(
      r'^(\d+)-(\d+)\.mp3$',
      caseSensitive: false,
    ).firstMatch(path.split('/').last);
    if (name == null || int.parse(name[1]!) != surah) return null;
    return int.parse(name[2]!);
  }

  /// Apart from the screen when it takes more than a moment.
  static Future<Uint8List> _unpack(ArchivedVerse verse, Uint8List raw) =>
      raw.length < 200 * 1024
      ? Future.sync(() => _unpacked(verse, raw))
      : Isolate.run(() => _unpacked(verse, raw));

  static Uint8List _unpacked(ArchivedVerse verse, Uint8List raw) {
    if (raw.length < 30) throw DamagedVerse(verse.ayah, 'too short');
    final header = ByteData.sublistView(raw);
    if (header.getUint32(0, Endian.little) != _fileSignature) {
      throw DamagedVerse(verse.ayah, 'not at its place');
    }
    final start =
        30 +
        header.getUint16(26, Endian.little) +
        header.getUint16(28, Endian.little);
    if (start + verse.packedBytes > raw.length) {
      throw DamagedVerse(verse.ayah, 'cut short');
    }
    final packed = Uint8List.sublistView(raw, start, start + verse.packedBytes);
    final bytes = verse.method == _stored
        ? Uint8List.fromList(packed)
        : _inflate(verse, packed);
    _check(verse, bytes);
    return bytes;
  }

  static void _check(ArchivedVerse verse, Uint8List bytes) {
    if (bytes.length != verse.bytes || getCrc32(bytes) != verse.crc) {
      throw DamagedVerse(verse.ayah, 'wrong checksum');
    }
    if (!isMp3(bytes)) throw DamagedVerse(verse.ayah, 'not an mp3');
  }

  /// Nothing tells what the file should be, but its site and its own frames.
  static void _checkUnknown(ArchivedVerse verse, Uint8List bytes, int? length) {
    if (length != null && bytes.length != length) {
      throw DamagedVerse(verse.ayah, 'cut short');
    }
    try {
      Mp3Sound.read(bytes);
    } on FormatException catch (e) {
      // It came whole, so this is how they have it: refused, its surah would
      // never be complete. It is heard, without the Wolof after it.
      if (length != null && Mp3Sound.isIn(bytes)) return;
      throw DamagedVerse(verse.ayah, e.message);
    }
  }

  static Uint8List _inflate(ArchivedVerse verse, Uint8List packed) {
    final output = _BoundedSink(verse);
    final input = ZLibDecoder(raw: true).startChunkedConversion(output);
    try {
      // In pieces: a damaged file stops at its announced size.
      for (var i = 0; i < packed.length; i += 16384) {
        input.add(
          Uint8List.sublistView(packed, i, min(i + 16384, packed.length)),
        );
      }
      input.close();
    } on FormatException {
      throw DamagedVerse(verse.ayah, 'unreadable');
    }
    return output.bytes.takeBytes();
  }

  /// Whether the bytes begin as an mp3 does: a tag, or a first frame.
  static bool isMp3(Uint8List bytes) =>
      bytes.length >= 1024 &&
      (bytes[0] == 0x49 && bytes[1] == 0x44 && bytes[2] == 0x33 ||
          bytes[0] == 0xFF &&
              const {0xFB, 0xFA, 0xF3, 0xF2}.contains(bytes[1]));
}

class _BoundedSink implements Sink<List<int>> {
  _BoundedSink(this.verse);

  final ArchivedVerse verse;
  final BytesBuilder bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> data) {
    bytes.add(data);
    if (bytes.length > verse.bytes) {
      throw DamagedVerse(verse.ayah, 'longer than announced');
    }
  }

  @override
  void close() {}
}
