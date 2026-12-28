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

  test('two verses parted in the middle of a frame are still heard', () {
    // As 2:75 of Abdul Basit, then 2:76.
    final before = Uint8List.fromList([
      ...whole,
      ...sound.take(150),
      ...tagAfter,
    ]);
    expect(Mp3Sound.read(before).bytes, sound);
    final after = Mp3Sound.read(Uint8List.sublistView(sound, 1));
    expect(after.bytes, Uint8List.sublistView(sound, fakeMp3FrameSize));
  });

  test('the frame of the length is found next to a checksum too', () {
    final file = fakeStereoMp3([128, 128, 128]);
    for (var at = 0; at < file.length; at += 417) {
      file[at + 1] = 0xFA;
    }
    // Where LAME puts it, then where it should be.
    expect(Mp3Sound.read(file).frameSizes, hasLength(3));
    file.setAll(36, [0, 0, ...ascii.encode('Info')]);
    expect(Mp3Sound.read(file).frameSizes, hasLength(3));
  });

  test('the format of Al-Husary is known', () {
    final read = Mp3Sound.read(fakeFoundationMp3(frames: 5));
    expect(read.format, (rate: 22050, isMono: false, kbps: 64));
    expect(read.bytes, hasLength(5 * fakeFoundationFrameSize));
  });

  test('the bit rate may change on the way', () {
    final file = fakeStereoMp3([128, 192, 160, 192]);
    final read = Mp3Sound.read(file);
    expect(read.format, (rate: 44100, isMono: false, kbps: null));
    expect(read.frameSizes, [417, 626, 522, 626]);
    expect(read.bytes, Uint8List.sublistView(file, 417));
    // The bit rate of the first frame, which is not a sound, does not count.
    final even = Mp3Sound.read(fakeStereoMp3([192, 192, 192]));
    expect(even.format.kbps, 192);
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

  test('a sound with a damaged frame is still one', () {
    final damaged = Uint8List.fromList(sound)
      ..fillRange(6 * fakeMp3FrameSize, 7 * fakeMp3FrameSize, 0);
    expect(() => Mp3Sound.read(damaged), throwsFormatException);
    expect(Mp3Sound.isIn(damaged), isTrue);
    expect(Mp3Sound.isIn(utf8.encode('<html>${'no ' * 900}')), isFalse);
    expect(Mp3Sound.isIn(Uint8List(0)), isFalse);
  });
}
