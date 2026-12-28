import 'dart:typed_data';

/// The sound of an mp3, without what
/// lies around it: tags, and the « Info » frame, which gives the length of its
/// own file. A player would believe it for two files put end to end.
class Mp3Sound {
  const Mp3Sound._(this.bytes, this.format, this.frameSizes);

  final Uint8List bytes;

  /// The same for two sounds that can follow each other in one file.
  final Mp3Format format;

  /// The bytes of each frame of [bytes].
  final List<int> frameSizes;

  static const List<int> _bitRates1 = [
    0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, //
  ];
  static const List<int> _bitRates2 = [
    0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, //
  ];
  static const List<int> _sampleRates1 = [44100, 48000, 32000];

  /// How far the first frame may be: some files begin with the end of a
  /// former sound.
  static const int _maxStart = 16 * 1024;

  /// Throws a [FormatException] on anything else, or when the last frame is
  /// cut: the file did not come whole.
  factory Mp3Sound.read(Uint8List file) {
    var end = file.length;
    final hasEnd = end >= 128 && _hasTag(file, end - 128, 'TAG');
    if (hasEnd) end -= 128;
    var at = _startOf(file, end) ?? (throw const FormatException('Not an mp3'));

    int? start;
    Mp3Format? format;
    final sizes = <int>[];
    while (at < end) {
      final frame = _frameAt(file, at, end);
      if (frame == null) throw FormatException('No mp3 frame at byte $at');
      if (at + frame.size > end) {
        // The file is whole, since its tag is there: it was cut that way when
        // the verses were parted. As 2:75 of Abdul Basit.
        if (hasEnd && start != null) {
          end = at;
          break;
        }
        throw const FormatException('The last frame is cut');
      }
      if (start == null) {
        final isInfo = [frame.sideEnd, frame.sideEnd + frame.checksum].any(
          (tag) =>
              _hasTag(file, at + tag, 'Info') ||
              _hasTag(file, at + tag, 'Xing'),
        );
        start = isInfo ? at + frame.size : at;
        if (isInfo) {
          // It is not a sound, and may have a bit rate of its own.
          at += frame.size;
          continue;
        }
      }
      final former = format ??= frame.format;
      if (!_goTogether(frame.format, former)) {
        throw const FormatException('The format changes inside the mp3');
      }
      if (frame.format.kbps != former.kbps) {
        format = (rate: former.rate, isMono: former.isMono, kbps: null);
      }
      sizes.add(frame.size);
      at += frame.size;
    }
    if (start == null || format == null || start >= end) {
      throw const FormatException('No sound');
    }
    return Mp3Sound._(Uint8List.sublistView(file, start, end), format, sizes);
  }

  /// Whether a player would find a sound: [Mp3Sound.read] may still refuse
  /// what follows.
  static bool isIn(Uint8List file) => _startOf(file, file.length) != null;

  static int? _startOf(Uint8List file, int end) {
    var at = 0;
    if (end > 10 && _hasTag(file, 0, 'ID3')) {
      at =
          10 +
          (file[6] << 21 | file[7] << 14 | file[8] << 7 | file[9]) +
          (file[5] & 0x10 != 0 ? 10 : 0);
    }
    final limit = at + _maxStart;
    while (!_beginsAt(file, at, end)) {
      if (++at >= end || at > limit) return null;
    }
    return at;
  }

  /// Three frames alike, one after the other: four bytes alone may lie.
  static bool _beginsAt(Uint8List file, int at, int end) {
    Mp3Format? format;
    for (var i = 0; i < 3; i++) {
      final frame = _frameAt(file, at, end);
      if (frame == null ||
          format != null && !_goTogether(frame.format, format)) {
        return false;
      }
      format = frame.format;
      at += frame.size;
      if (at == end) return true;
    }
    return true;
  }

  static bool _goTogether(Mp3Format a, Mp3Format b) =>
      a.rate == b.rate && a.isMono == b.isMono;

  /// `sideEnd`: where the sound starts, its checksum left out. Encoders
  /// forget the checksum when they place the « Info » mark.
  static ({int size, int sideEnd, int checksum, Mp3Format format})? _frameAt(
    Uint8List file,
    int at,
    int end,
  ) {
    // Layer III, of MPEG 1 or 2.
    if (at + 4 > end || file[at] != 0xFF || file[at + 1] & 0xF6 != 0xF2) {
      return null;
    }
    final isMpeg1 = file[at + 1] & 0x08 != 0;
    final bitRate = file[at + 2] >> 4;
    final sampleRate = file[at + 2] >> 2 & 3;
    if (bitRate == 0 || bitRate == 15 || sampleRate == 3) return null;
    final kbps = (isMpeg1 ? _bitRates1 : _bitRates2)[bitRate];
    final rate = _sampleRates1[sampleRate] ~/ (isMpeg1 ? 1 : 2);
    final isMono = file[at + 3] >> 6 == 3;
    final padding = file[at + 2] >> 1 & 1;
    final checksum = file[at + 1] & 1 == 0 ? 2 : 0;
    return (
      size: (isMpeg1 ? 144 : 72) * kbps * 1000 ~/ rate + padding,
      sideEnd: 4 + (isMpeg1 ? (isMono ? 17 : 32) : (isMono ? 9 : 17)),
      checksum: checksum,
      format: (rate: rate, isMono: isMono, kbps: kbps),
    );
  }

  static bool _hasTag(Uint8List bytes, int at, String tag) {
    if (at + tag.length > bytes.length) return false;
    for (var i = 0; i < tag.length; i++) {
      if (bytes[at + i] != tag.codeUnitAt(i)) return false;
    }
    return true;
  }
}

/// [kbps] is null when it changes from a frame to another.
typedef Mp3Format = ({int rate, bool isMono, int? kbps});
