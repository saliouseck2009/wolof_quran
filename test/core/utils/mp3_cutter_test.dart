import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/utils/mp3_cutter.dart';
import 'package:wolof_quran/core/utils/mp3_duration_parser.dart';

import '../../support/fake_mp3.dart';

void main() {
  const size = fakeMp3FrameSize;
  const main = fakeMp3MainStart;

  /// Position of the frames of [bytes], the info frame left out.
  List<int> framesOf(Uint8List bytes) {
    const bitrates = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192];
    final starts = <int>[];
    for (var i = 0; i < bytes.length - 4;) {
      expect(bytes[i], 0xFF, reason: 'a frame begins at $i');
      starts.add(i);
      i += 144 * bitrates[bytes[i + 2] >> 4] * 1000 ~/ 44100;
    }
    return starts.skip(1).toList();
  }

  /// What the info frame says: number of frames, samples to skip, padding.
  ({int frames, int skip, int padding}) infoOf(Uint8List bytes) {
    expect(ascii.decode(bytes.sublist(main, main + 4)), 'Xing');
    final data = ByteData.sublistView(bytes, main);
    expect(data.getUint32(12), bytes.length);
    return (
      frames: data.getUint32(8),
      skip: data.getUint8(137) << 4 | data.getUint8(138) >> 4,
      padding: (data.getUint8(138) & 15) << 8 | data.getUint8(139),
    );
  }

  test('starts at the exact sample', () {
    final source = fakeMp3();
    for (final start in [500, 1000, 1007, 1013, 1020, 2222]) {
      final cut = Mp3Cutter(source).cut([Mp3Passage(start)]);
      final info = infoOf(cut.bytes);
      final frames = framesOf(cut.bytes);
      expect(info.frames, frames.length);
      // The first frame kept, found from the ones copied to the end.
      final first = 100 - frames.length;
      final played = first * 1152 + info.skip + 529;
      final wanted = (start * 44.1).round() + 576 + 529;
      expect(played, wanted, reason: 'start $start');
      // From two frames on, Apple drops too much.
      expect(info.skip, lessThan(2 * 1152));
      expect(info.padding, 700);
      final samples = 100 * 1152 - wanted - (700 - 529);
      expect(cut.duration.inMilliseconds, samples * 1000 ~/ 44100);
    }
  });

  test('the first frame borrows nothing, the others are copied', () {
    final source = fakeMp3(borrowed: 77);
    final cut = Mp3Cutter(source).cut([const Mp3Passage(1000)]).bytes;
    final frames = framesOf(cut);
    final index = 100 - frames.length; // among the frames of sound
    final original = (index + 1) * size; // after the info frame
    final opening = cut.sublist(frames[0], frames[1]);

    expect(opening[4], 0);
    expect(opening[5] & 0x80, 0);
    // Its own sound: 77 bytes from before, then its first bytes.
    expect(
      opening.sublist(main, main + 77),
      source.sublist(original - 77, original),
    );
    expect(
      opening.sublist(main + 77, main + 77 + 110),
      source.sublist(original + main, original + main + 110),
    );
    // At its end, what the next frame borrows.
    expect(
      opening.sublist(opening.length - 77),
      source.sublist(original + size - 77, original + size),
    );
    expect(cut.sublist(frames[1]), source.sublist(original + size));
  });

  test('puts several passages one after the other', () {
    final cut = Mp3Cutter(fakeMp3()).cut([
      const Mp3Passage(300, 800),
      const Mp3Passage(1200, 1500),
      const Mp3Passage(2000),
    ]);
    expect(infoOf(cut.bytes).frames, framesOf(cut.bytes).length);
    // 100 frames of 26.12 ms, minus the two delays and the padding.
    const whole = 2612 - 25 - 4;
    // A silent frame (26 ms) comes before each passage but the first.
    expect(
      cut.duration.inMilliseconds,
      closeTo(500 + 300 + (whole - 2000) + 2 * 26, 45),
    );
  });

  test('a passage that ends before the file has no padding', () {
    final cut = Mp3Cutter(fakeMp3()).cut([const Mp3Passage(300, 800)]);
    expect(infoOf(cut.bytes).padding, 0);
    expect(cut.duration.inMilliseconds, closeTo(500, 14));
  });

  test('the duration read by the app is close to the real one', () {
    final source = fakeMp3();
    expect(Mp3Cutter(source).durationMs, 100 * 1152 * 1000 ~/ 44100);
    final cut = Mp3Cutter(source).cut([const Mp3Passage(1000)]);
    final read = Mp3DurationParser.parseDurationMs(
      cut.bytes,
      cut.bytes.length,
    )!;
    // It counts whole frames, with the samples to skip.
    expect(read, closeTo(cut.duration.inMilliseconds, 80));
  });

  test('refuses what it cannot cut', () {
    expect(() => Mp3Cutter(Uint8List(0)), throwsFormatException);
    expect(() => Mp3Cutter(Uint8List(5000)), throwsFormatException);
    expect(
      () => Mp3Cutter(Uint8List(2000)..setAll(0, ascii.encode('ID3'))),
      throwsFormatException,
    );
    final mp3 = Mp3Cutter(fakeMp3());
    expect(() => mp3.cut([const Mp3Passage(9000)]), throwsFormatException);
    expect(() => mp3.cut([const Mp3Passage(1000, 900)]), throwsFormatException);
  });
}
