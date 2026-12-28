import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/utils/mp3_sound.dart';

import '../../support/fake_mp3.dart';

void main() {
  final whole = fakeMp3(frames: 12);
  final sound = Uint8List.sublistView(whole, fakeMp3FrameSize);

  Uint8List tagBefore(int size) => Uint8List.fromList([
    ...ascii.encode('ID3'),
    4, 0, 0, //
    0, 0, size >> 7, size & 127,
    ...List.filled(size, 0),
  ]);
  final tagAfter = [...ascii.encode('TAG'), ...List.filled(125, 32)];

  test('only the sound is left, with its format', () {
    for (final file in [
      whole,
      sound,
      Uint8List.fromList([...tagBefore(300), ...whole, ...tagAfter]),
      // As 6:134 of Al-Husary: the end of a former sound before the first one.
      Uint8List.fromList([
        ...tagBefore(300),
        ...List.generate(131, (i) => i * 7 % 255),
        ...sound,
        ...tagAfter,
      ]),
    ]) {
      final read = Mp3Sound.read(file);
      expect(read.bytes, sound);
      expect(read.format, (rate: 44100, isMono: true, kbps: 64));
    }
  });

  test('the format of Al-Husary is known', () {
    final read = Mp3Sound.read(fakeFoundationMp3(frames: 5));
    expect(read.format, (rate: 22050, isMono: false, kbps: 64));
    expect(read.bytes, hasLength(5 * fakeFoundationFrameSize));
  });

  test('a file that did not come whole, or is not a sound, is refused', () {
    for (final file in [
      Uint8List.sublistView(whole, 0, whole.length - 10),
      Uint8List.fromList([...sound, 1, 2, 3, 4]),
      Uint8List.fromList(utf8.encode('<html>not found</html>')),
      Uint8List(0),
      // The rate changes on the way.
      Uint8List.fromList([...sound, ...fakeFoundationMp3(frames: 4)]),
    ]) {
      expect(() => Mp3Sound.read(file), throwsFormatException);
    }
  });
}
