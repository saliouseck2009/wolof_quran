import 'dart:convert';
import 'dart:typed_data';

import 'mp3_sound.dart';

/// One mp3 out of a recitation in stereo and our Wolof, which is in mono:
/// nothing is decoded nor encoded again, and both keep their exact sound.
///
/// A file may not go from stereo to mono, so each frame of the Wolof becomes a
/// joint stereo one whose second channel, the difference between left and
/// right, is empty. The bit rate changes on the way, which an mp3 may do once
/// its first frame gives its length.
class Mp3Joint {
  const Mp3Joint._();

  /// Changes when the same two files give another one: those already made on
  /// the phone are then made again.
  static const int revision = 2;

  /// The silence between the two: their files cannot be given any.
  static const Duration rest = Duration(microseconds: _restFrames * 26122);
  static const int _restFrames = 12;

  /// In a joint stereo frame, a sound in the middle is √2 times quieter.
  static const int _middle = 2;

  static const int _headerSize = 417; // 128 kbit/s

  /// Whether [join] may be asked for.
  static bool canJoin(Mp3Sound recitation, Mp3Sound wolof) =>
      recitation.format.rate == 44100 &&
      !recitation.format.isMono &&
      wolof.format == (rate: 44100, isMono: true, kbps: 64);

  /// [gain] makes the Wolof louder or quieter, in steps of 1.5 dB.
  ///
  /// Throws a [FormatException] when [wolof] was not made by
  /// `docs/quiz/recitateurs/preparer.py`.
  static Uint8List join(Mp3Sound recitation, Mp3Sound wolof, {int gain = 0}) {
    final frames = _Frames();
    for (var i = 0; i < _restFrames; i++) {
      frames.add(const []);
    }
    var at = 0;
    for (final size in wolof.frameSizes) {
      frames.add(
        _inStereo(Uint8List.sublistView(wolof.bytes, at, at + size), gain),
      );
      at += size;
    }
    final sizes = [...recitation.frameSizes, ...frames.sizes];
    return (BytesBuilder(copy: false)
          ..add(_header(sizes))
          ..add(recitation.bytes)
          ..add(frames.bytes.takeBytes()))
        .takeBytes();
  }

  /// What follows the four bytes of the header of a frame.
  static Uint8List _inStereo(Uint8List frame, int gain) {
    final from = _BitReader(frame, 4);
    final to = _BitWriter(32);
    // Each frame holds all of its own sound: no byte borrowed from another.
    if (frame[1] & 1 == 0 || from.read(9) != 0) {
      throw const FormatException('Not a frame of our Wolof');
    }
    to.write(0, 9);
    from.read(5); // private bits
    to
      ..write(0, 3)
      ..write(from.read(4), 4) // what the second granule shares
      ..write(0, 4);
    for (var granule = 0; granule < 2; granule++) {
      to
        ..write(from.read(12), 12) // its length
        ..write(from.read(9), 9);
      final loudness = from.read(8);
      to.write(
        loudness == 0 ? 0 : (loudness + _middle + gain).clamp(1, 255),
        8,
      );
      final how = from.read(30);
      // The empty channel. A decoder adds the first one to it before it turns
      // each into sound, with the windows given for each: without those of the
      // first, every attack of the voice would crackle in the right ear.
      final windows = how >> 22 & 0xF;
      to
        ..write(how, 30)
        ..write(0, 33)
        ..write(windows & 8 == 0 ? 0 : windows, 4)
        ..write(0, 22);
    }
    return (BytesBuilder(copy: false)
          ..add(to.bytes)
          ..add(Uint8List.sublistView(frame, 21)))
        .takeBytes();
  }

  /// A silent frame that gives the number of frames, the size, and where each
  /// hundredth of the length is: without it, a player guesses the length from
  /// the first bit rate it sees.
  static Uint8List _header(List<int> sizes) {
    final starts = <int>[];
    var total = _headerSize;
    for (final size in sizes) {
      starts.add(total);
      total += size;
    }
    final header = Uint8List(_headerSize)
      ..setAll(0, [0xFF, 0xFB, 0x90, 0x60])
      ..setAll(36, ascii.encode('Xing'));
    ByteData.sublistView(header)
      ..setUint32(40, 7) // the three that follow are given
      ..setUint32(44, sizes.length)
      ..setUint32(48, total);
    for (var i = 0; i < 100; i++) {
      header[52 + i] = starts[i * sizes.length ~/ 100] * 256 ~/ total;
    }
    return header;
  }
}

/// Joint stereo frames at 80 kbit/s: the first rate where those of our Wolof
/// have room for a second channel.
class _Frames {
  final bytes = BytesBuilder(copy: false);
  final sizes = <int>[];
  int _late = 0;

  void add(List<int> content) {
    _late += 144 * 80000 % 44100;
    final isLonger = _late >= 44100;
    if (isLonger) _late -= 44100;
    final size = 144 * 80000 ~/ 44100 + (isLonger ? 1 : 0);
    if (4 + content.length > size) {
      throw const FormatException('Too long for its frame');
    }
    bytes.add(
      Uint8List(size)
        ..setAll(0, [0xFF, 0xFB, 0x60 | (isLonger ? 2 : 0), 0x60])
        ..setAll(4, content),
    );
    sizes.add(size);
  }
}

class _BitReader {
  _BitReader(this._bytes, int start) : _at = start * 8;

  final Uint8List _bytes;
  int _at;

  int read(int count) {
    var value = 0;
    for (var i = 0; i < count; i++, _at++) {
      value = value << 1 | _bytes[_at >> 3] >> (7 - (_at & 7)) & 1;
    }
    return value;
  }
}

class _BitWriter {
  _BitWriter(int size) : bytes = Uint8List(size);

  final Uint8List bytes;
  int _at = 0;

  void write(int value, int count) {
    for (var i = count - 1; i >= 0; i--, _at++) {
      final bit = i < 63 ? value >> i & 1 : 0;
      bytes[_at >> 3] |= bit << (7 - (_at & 7));
    }
  }
}
