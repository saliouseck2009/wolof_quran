import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/utils/mp3_joint.dart';
import 'package:wolof_quran/core/utils/mp3_sound.dart';

import '../../support/fake_mp3.dart';

void main() {
  int bits(Uint8List bytes, int start, int count) {
    var value = 0;
    for (var i = start; i < start + count; i++) {
      value = value * 2 + (bytes[i ~/ 8] >> (7 - i % 8) & 1);
    }
    return value;
  }

  /// A verse of our Wolof, whose frames all say something different.
  Mp3Sound wolofOf({int frames = 8, int? loudness}) {
    final bytes = Uint8List.sublistView(
      fakeMp3(frames: frames, borrowed: 0),
      fakeMp3FrameSize,
    );
    final random = Random(3);
    for (var at = 0; at < bytes.length; at += fakeMp3FrameSize) {
      // All but the nine bits that say what is borrowed.
      bytes[at + 5] = random.nextInt(128);
      for (var i = 6; i < fakeMp3MainStart; i++) {
        bytes[at + i] = random.nextInt(255);
      }
      if (loudness == null) continue;
      for (final start in const [32 + 18 + 21, 32 + 18 + 59 + 21]) {
        for (var i = 0; i < 8; i++) {
          final byte = at + (start + i) ~/ 8;
          final bit = 1 << (7 - (start + i) % 8);
          bytes[byte] = bytes[byte] & ~bit | (loudness >> (7 - i) & 1) * bit;
        }
      }
    }
    return Mp3Sound.read(bytes);
  }

  final recitation = Mp3Sound.read(fakeStereoMp3([128, 128, 128, 128]));

  /// The frames of a joined file after its header, one by one.
  List<Uint8List> framesOf(Uint8List file) {
    final sound = Mp3Sound.read(file);
    var at = 0;
    return [
      for (final size in sound.frameSizes)
        Uint8List.sublistView(sound.bytes, at, at += size),
    ];
  }

  test('the recitation is untouched, a rest and the Wolof follow it', () {
    final wolof = wolofOf();
    final file = Mp3Joint.join(recitation, wolof);
    final sound = Mp3Sound.read(file);

    expect(sound.format, (rate: 44100, isMono: false, kbps: null));
    expect(sound.frameSizes, hasLength(4 + 12 + 8));
    expect(
      Uint8List.sublistView(sound.bytes, 0, recitation.bytes.length),
      recitation.bytes,
    );
    final rest = framesOf(file).sublist(4, 16);
    expect(rest.every((frame) => frame.skip(4).every((b) => b == 0)), isTrue);
    expect(Mp3Joint.rest.inMilliseconds, 313);
  });

  test('a frame of the Wolof says the same, with an empty second channel', () {
    final wolof = wolofOf(loudness: 150);
    final frames = framesOf(Mp3Joint.join(recitation, wolof)).sublist(16);
    var attacks = 0;
    for (final (index, frame) in frames.indexed) {
      final from = Uint8List.sublistView(
        wolof.bytes,
        index * fakeMp3FrameSize,
        (index + 1) * fakeMp3FrameSize,
      );
      // Its sound.
      expect(frame.sublist(36, 36 + 187), from.sublist(21));
      expect(frame.skip(36 + 187).every((byte) => byte == 0), isTrue);
      // What says how to read it.
      expect(bits(frame, 32, 12), 0);
      expect(bits(frame, 44, 4), bits(from, 46, 4));
      expect(bits(frame, 48, 4), 0);
      for (var granule = 0; granule < 2; granule++) {
        final of = 32 + 18 + granule * 59;
        final to = 32 + 20 + granule * 118;
        expect(bits(frame, to, 21), bits(from, of, 21));
        expect(bits(frame, to + 21, 8), 152, reason: 'as loud in stereo');
        expect(bits(frame, to + 29, 30), bits(from, of + 29, 30));
        // The second channel has nothing but the windows of the first: a
        // decoder uses its own to make the sound of the right ear.
        final windows = bits(from, of + 33, 4);
        expect(bits(frame, to + 59, 33), 0);
        expect(bits(frame, to + 59 + 33, 4), windows < 8 ? 0 : windows);
        expect(bits(frame, to + 59 + 37, 22), 0);
        if (windows >= 8) attacks++;
      }
    }
    expect(attacks, inInclusiveRange(1, 15), reason: 'both cases were seen');
  });

  test('the Wolof takes the volume of the voice, and never goes too far', () {
    int loudness(int from, int gain) => bits(
      framesOf(
        Mp3Joint.join(recitation, wolofOf(loudness: from), gain: gain),
      ).last,
      32 + 20 + 21,
      8,
    );
    expect(loudness(150, -4), 148);
    expect(loudness(150, 1), 153);
    expect(loudness(255, 1), 255);
    expect(loudness(2, -6), 1);
    expect(loudness(0, 1), 0, reason: 'a silence stays one');
  });

  test('the first frame gives the length and where each moment is', () {
    final file = Mp3Joint.join(
      Mp3Sound.read(fakeStereoMp3(List.filled(90, 192))),
      wolofOf(frames: 98),
    );
    final header = ByteData.sublistView(file);
    expect(ascii.decode(file.sublist(36, 40)), 'Xing');
    expect(header.getUint32(44), 200);
    expect(header.getUint32(48), file.length);
    final places = file.sublist(52, 152);
    expect(places.first, 417 * 256 ~/ file.length);
    for (var i = 1; i < 100; i++) {
      expect(places[i], greaterThanOrEqualTo(places[i - 1]));
    }
    // Half of the frames, but more than half of the bytes.
    expect(places[50], greaterThan(150));
  });

  test('only a voice in stereo at 44.1 kHz takes our Wolof', () {
    final wolof = wolofOf();
    bool can(Uint8List file) => Mp3Joint.canJoin(Mp3Sound.read(file), wolof);
    expect(can(fakeStereoMp3([128, 128, 128])), isTrue);
    expect(can(fakeStereoMp3([128, 192, 160])), isTrue);
    expect(can(fakeFoundationMp3(frames: 4)), isFalse);
    expect(can(fakeMp3(frames: 4)), isFalse);
    expect(Mp3Joint.canJoin(recitation, recitation), isFalse);
  });

  test('a Wolof that is not ours is refused', () {
    final borrowing = Mp3Sound.read(fakeMp3(frames: 4, borrowed: 40));
    expect(() => Mp3Joint.join(recitation, borrowing), throwsFormatException);
  });
}
