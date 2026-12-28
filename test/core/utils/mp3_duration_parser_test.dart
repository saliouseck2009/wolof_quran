import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/utils/mp3_duration_parser.dart';

import '../../support/fake_mp3.dart';

void main() {
  int? milliseconds(Uint8List file) =>
      Mp3DurationParser.parseDurationMs(file, file.length);

  test('the end of a former sound is not taken for a frame', () {
    // As 4:109 of Abdul Basit, said to last 197 s instead of 33.
    final file = Uint8List.fromList([
      0x12, 0xFF, 0xF3, 0x18, 0xC4, // looks like 8 kbit/s
      ...List.filled(300, 0x55),
      ...Uint8List.sublistView(fakeStereoMp3(List.filled(100, 128)), 417),
    ]);
    expect(milliseconds(file), closeTo(100 * 417 / 16, 25));
  });

  test('the frame that gives the length is believed', () {
    expect(milliseconds(fakeStereoMp3([128, 192, 160, 192])), 104);
    expect(milliseconds(fakeFoundationMp3(frames: 40)), 1044);
  });

  test('a single frame is enough', () {
    final one = Uint8List.sublistView(fakeStereoMp3([128]), 417);
    expect(milliseconds(one), 26);
    expect(milliseconds(Uint8List(500)), isNull);
  });
}
