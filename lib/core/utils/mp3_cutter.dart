import 'dart:math';
import 'dart:typed_data';

/// A part of a sound to keep, in milliseconds. Without [endMs], it goes to
/// the end of the file.
class Mp3Passage {
  final int startMs;
  final int? endMs;

  const Mp3Passage(this.startMs, [this.endMs]);
}

/// Cuts an mp3 at an exact sample without encoding it again.
///
/// Starting a player in the middle of an mp3 leaves up to 0.1 s of silence: a
/// frame borrows bytes from the ones before it, which the player skipped. So
/// the frames are copied into a new file that begins with:
///  1. an info frame, whose "encoder delay" tells how many samples to skip
///     (Apple can drop too much from two frames on, so it stays below when it
///     can);
///  2. the frame before the passage, repacked with the bytes it borrows.
///
/// The model and its checks are in `docs/quiz/decoupe-wolof/recopier.py`.
/// Pure Dart, for an isolate. Throws a [FormatException] on a file it cannot
/// read: the caller then keeps the whole file.
class Mp3Cutter {
  /// Samples every decoder adds in front.
  static const int _decoderDelay = 529;

  /// Highest value of the 12 bits of an encoder delay.
  static const int _maxDelay = 4095;

  /// The sound is right this many samples after the first decoded frame.
  static const int _settling = 576 + 481;

  final Uint8List _bytes;
  final List<_Frame> _frames;
  final int? _delay;
  final int _padding;

  Mp3Cutter._(this._bytes, this._frames, this._delay, this._padding);

  factory Mp3Cutter(Uint8List bytes) {
    var position = 0;
    if (bytes.length > 10 && _hasTag(bytes, 0, 'ID3')) {
      position =
          10 +
          (bytes[6] << 21 | bytes[7] << 14 | bytes[8] << 7 | bytes[9]) +
          (bytes[5] & 0x10 != 0 ? 10 : 0);
    }
    final frames = <_Frame>[];
    while (position < bytes.length - 4) {
      final frame = _Frame.read(bytes, position);
      if (frame == null) {
        if (frames.isNotEmpty) break;
        position++;
        continue;
      }
      if (frame.end > bytes.length) break;
      frames.add(frame);
      position = frame.end;
    }
    if (frames.length < 3) throw const FormatException('Not an mp3');

    // The info frame is not sound; it may give the encoder delay.
    int? delay;
    var padding = 0;
    final tag = frames.first.mainStart;
    if (_hasTag(bytes, tag, 'Xing') || _hasTag(bytes, tag, 'Info')) {
      final flags = bytes[tag + 7];
      final encoder =
          tag +
          8 +
          4 * (flags & 1) +
          4 * (flags >> 1 & 1) +
          100 * (flags >> 2 & 1) +
          4 * (flags >> 3 & 1);
      if (encoder + 24 <= bytes.length &&
          ['LAME', 'Lavf', 'Lavc'].any((n) => _hasTag(bytes, encoder, n))) {
        delay = bytes[encoder + 21] << 4 | bytes[encoder + 22] >> 4;
        padding = (bytes[encoder + 22] & 15) << 8 | bytes[encoder + 23];
      }
      frames.removeAt(0);
    }
    final first = frames.first;
    if (frames.any((frame) => !frame.isLike(first))) {
      throw const FormatException('The format changes inside the mp3');
    }
    return Mp3Cutter._(bytes, frames, delay, padding);
  }

  int get _rate => _frames.first.sampleRate;
  int get _samples => _frames.first.samples;

  /// Length of the whole file, all frames counted.
  int get durationMs => _frames.length * _samples * 1000 ~/ _rate;

  /// The [passages] one after the other, in a file of their own. The first one
  /// starts at the exact sample, the others at the nearest frame (13 ms).
  Mp3Cut cut(List<Mp3Passage> passages) {
    final delay = _delay;
    final shift = delay == null ? 0 : delay + _decoderDelay;
    int sample(int ms) => (ms * _rate / 1000).round() + shift;
    int endFrame(Mp3Passage passage) => passage.endMs == null
        ? _frames.length
        : min((sample(passage.endMs!) / _samples).round(), _frames.length);

    final target = sample(passages.first.startMs);
    final at = target ~/ _samples;
    if (at >= _frames.length - 1) {
      throw const FormatException('Starts too late');
    }

    final before = target - (at - 1) * _samples >= _settling ? 1 : 2;
    int? start;
    Uint8List? opening;
    // One frame earlier when the repacked frame does not fit.
    for (var extra = 0; extra < 4 && opening == null; extra++) {
      start = max(0, at - before - extra);
      opening = _repacked(start);
    }
    if (opening == null) throw const FormatException('Too much borrowed data');
    final skip = target - start! * _samples - _decoderDelay;
    if (skip < 0 || skip > _maxDelay) throw const FormatException('Bad delay');

    final sound = BytesBuilder(copy: false)..add(opening);
    final sizes = <int>[opening.length];
    void copy(int from, int to) {
      if (from >= to) throw const FormatException('Empty passage');
      sound.add(
        Uint8List.sublistView(
          _bytes,
          _frames[from].position,
          _frames[to - 1].end,
        ),
      );
      sizes.addAll([for (var i = from; i < to; i++) _frames[i].size]);
    }

    copy(start + 1, endFrame(passages.first));
    for (final passage in passages.skip(1)) {
      final from = (sample(passage.startMs) / _samples).round();
      if (from >= _frames.length) {
        throw const FormatException('Starts too late');
      }
      final silence = _silenceBefore(from);
      sound.add(silence);
      sizes.add(silence.length);
      copy(from, endFrame(passage));
    }

    final padding = passages.last.endMs == null ? _padding : 0;
    final info = _infoFrame(_frames[start + 1], sizes, skip, padding);
    final played =
        sizes.length * _samples -
        skip -
        _decoderDelay -
        max(0, padding - _decoderDelay);
    return Mp3Cut(
      (BytesBuilder(copy: false)
            ..add(info)
            ..add(sound.takeBytes()))
          .takeBytes(),
      Duration(microseconds: played * 1000000 ~/ _rate),
    );
  }

  /// Bytes borrowed by the frame [index] from the ones before it. Fewer when
  /// the file begins inside a sound: the rest is read as silence.
  Uint8List _borrowedBy(int index) {
    final needed = _frames[index].borrowed;
    final result = Uint8List(needed);
    var missing = needed;
    for (var i = index - 1; i >= 0 && missing > 0; i--) {
      final frame = _frames[i];
      final taken = min(missing, frame.end - frame.mainStart);
      result.setRange(
        missing - taken,
        missing,
        Uint8List.sublistView(_bytes, frame.end - taken, frame.end),
      );
      missing -= taken;
    }
    return result;
  }

  /// The frame [index] with its own bytes, and the ones the next frame borrows
  /// at its end. Null when no frame is large enough.
  Uint8List? _repacked(int index) {
    final frame = _frames[index];
    final data =
        (BytesBuilder(copy: false)
              ..add(_borrowedBy(index))
              ..add(Uint8List.sublistView(_bytes, frame.mainStart, frame.end)))
            .takeBytes();
    final lent = min(_frames[index + 1].borrowed, data.length);
    final own = min(frame.usedBytes, data.length - lent);
    final result = frame.silent(own + lent);
    if (result == null) return null;
    final main = 4 + frame.sideSize;
    result.setRange(4, main, _bytes, frame.sideStart);
    result[4] = 0; // borrows nothing any more
    if (frame.isMpeg1) result[5] &= 0x7F;
    result.setRange(main, main + own, data);
    result.setRange(
      result.length - lent,
      result.length,
      data,
      data.length - lent,
    );
    return result;
  }

  /// A silent frame carrying what the frame [index] borrows.
  Uint8List _silenceBefore(int index) {
    final borrowed = _borrowedBy(index);
    final result = _frames[index].silent(borrowed.length);
    if (result == null) throw const FormatException('Too much borrowed data');
    result.setRange(result.length - borrowed.length, result.length, borrowed);
    return result;
  }

  Uint8List _infoFrame(_Frame like, List<int> sizes, int delay, int padding) {
    final info = like.silent(156);
    if (info == null) throw const FormatException('No room for the info');
    final total = info.length + sizes.fold<int>(0, (sum, size) => sum + size);
    final data = ByteData.sublistView(info, 4 + like.sideSize);
    void text(int at, String value) {
      for (var i = 0; i < value.length; i++) {
        data.setUint8(at + i, value.codeUnitAt(i));
      }
    }

    text(0, 'Xing');
    data
      ..setUint32(4, 7) // number of frames, size, table of contents
      ..setUint32(8, sizes.length)
      ..setUint32(12, total);
    var position = info.length;
    var frame = 0;
    for (var percent = 0; percent < 100; percent++) {
      final wanted = percent * sizes.length ~/ 100;
      while (frame < wanted) {
        position += sizes[frame++];
      }
      data.setUint8(16 + percent, min(255, position * 256 ~/ total));
    }
    text(116, 'LAME3.100');
    data
      ..setUint8(137, delay >> 4)
      ..setUint8(138, (delay & 15) << 4 | padding >> 8)
      ..setUint8(139, padding & 255);
    return info;
  }

  static bool _hasTag(Uint8List bytes, int at, String tag) {
    if (at + tag.length > bytes.length) return false;
    for (var i = 0; i < tag.length; i++) {
      if (bytes[at + i] != tag.codeUnitAt(i)) return false;
    }
    return true;
  }
}

/// A new mp3 and the length of what is heard.
class Mp3Cut {
  final Uint8List bytes;
  final Duration duration;

  const Mp3Cut(this.bytes, this.duration);
}

/// One frame of an MPEG 1, 2 or 2.5 layer III file.
class _Frame {
  static const _bitratesMpeg1 = [
    0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, //
  ];
  static const _bitratesMpeg2 = [
    0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, //
  ];
  static const _sampleRates = {
    3: [44100, 48000, 32000],
    2: [22050, 24000, 16000],
    0: [11025, 12000, 8000],
  };

  final Uint8List _bytes;
  final int position;
  final int size;

  _Frame._(this._bytes, this.position, this.size);

  static _Frame? read(Uint8List bytes, int position) {
    if (position + 4 > bytes.length) return null;
    if (bytes[position] != 0xFF || bytes[position + 1] & 0xE0 != 0xE0) {
      return null;
    }
    final version = bytes[position + 1] >> 3 & 3;
    final layer = bytes[position + 1] >> 1 & 3;
    final bitrate = bytes[position + 2] >> 4;
    final rate = bytes[position + 2] >> 2 & 3;
    if (version == 1 || layer != 1 || bitrate == 0 || bitrate == 15) {
      return null;
    }
    if (rate == 3) return null;
    return _Frame._(
      bytes,
      position,
      _size(version, _sampleRates[version]![rate], bitrate) +
          (bytes[position + 2] >> 1 & 1),
    );
  }

  static int _size(int version, int sampleRate, int bitrate) => version == 3
      ? 144 * _bitratesMpeg1[bitrate] * 1000 ~/ sampleRate
      : 72 * _bitratesMpeg2[bitrate] * 1000 ~/ sampleRate;

  int get _version => _bytes[position + 1] >> 3 & 3;
  int get _rateIndex => _bytes[position + 2] >> 2 & 3;
  bool get isMpeg1 => _version == 3;
  bool get isMono => _bytes[position + 3] >> 6 == 3;
  int get sampleRate => _sampleRates[_version]![_rateIndex];
  int get samples => isMpeg1 ? 1152 : 576;
  int get end => position + size;

  int get sideSize => isMpeg1 ? (isMono ? 17 : 32) : (isMono ? 9 : 17);
  int get sideStart => position + (_bytes[position + 1] & 1 == 1 ? 4 : 6);

  /// Where the sound data begins, after the header and the side information.
  int get mainStart => sideStart + sideSize;

  bool isLike(_Frame other) =>
      _version == other._version &&
      _rateIndex == other._rateIndex &&
      isMono == other.isMono;

  /// Bytes of its sound that are stored in the frames before it.
  int get borrowed => isMpeg1
      ? _bytes[sideStart] << 1 | _bytes[sideStart + 1] >> 7
      : _bytes[sideStart];

  /// Bytes of sound data; the rest of the frame is stuffing.
  int get usedBytes {
    final channels = isMono ? 1 : 2;
    final first = isMpeg1 ? 9 + (isMono ? 5 : 3) + 4 * channels : 8 + channels;
    final step = isMpeg1 ? 59 : 63;
    final parts = isMpeg1 ? 2 * channels : channels;
    var bits = 0;
    for (var part = 0; part < parts; part++) {
      bits += _sideBits(first + part * step, 12);
    }
    return (bits + 7) ~/ 8;
  }

  int _sideBits(int at, int count) {
    var value = 0;
    for (var bit = at; bit < at + count; bit++) {
      value = value << 1 | _bytes[sideStart + bit ~/ 8] >> (7 - bit % 8) & 1;
    }
    return value;
  }

  /// A silent frame of the same format, with at least [room] bytes for the
  /// sound data. Null when even the largest one is too small.
  Uint8List? silent(int room) {
    for (var bitrate = 1; bitrate < 15; bitrate++) {
      final size = _size(_version, sampleRate, bitrate);
      if (size - 4 - sideSize < room) continue;
      return Uint8List(size)
        ..[0] = 0xFF
        ..[1] = _bytes[position + 1] | 1
        ..[2] = bitrate << 4 | _rateIndex << 2 | _bytes[position + 2] & 1
        ..[3] = _bytes[position + 3];
    }
    return null;
  }
}
