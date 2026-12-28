import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// An mp3 in mono at 44.1 kHz whose frames all hold different bytes. It is not
/// music, but its structure is real: 26 ms a frame, and each one borrows
/// [borrowed] bytes from the ones before it.
Uint8List fakeMp3({
  int frames = 100,
  int borrowed = 40,
  int encoderDelay = 576,
  int padding = 700,
  int seed = 1,
}) {
  final random = Random(seed);
  final result = BytesBuilder();
  final info = _frame(borrowed: 0, used: 0);
  info.setAll(21, ascii.encode('Info'));
  info[28] = 1; // the number of frames only
  ByteData.sublistView(info).setUint32(29, frames);
  info.setAll(33, ascii.encode('LAME3.100'));
  info[54] = encoderDelay >> 4;
  info[55] = (encoderDelay & 15) << 4 | padding >> 8;
  info[56] = padding & 255;
  result.add(info);
  for (var i = 0; i < frames; i++) {
    final frame = _frame(borrowed: i == 0 ? 0 : borrowed, used: 200);
    for (var j = fakeMp3MainStart; j < frame.length; j++) {
      frame[j] = random.nextInt(255); // never 0xFF, the mark of a frame
    }
    result.add(frame);
  }
  return result.takeBytes();
}

const int fakeMp3FrameSize = 208; // 64 kbit/s
const int fakeMp3MainStart = 21; // header and side information

Uint8List _frame({required int borrowed, required int used}) {
  final frame = Uint8List(fakeMp3FrameSize)
    ..setAll(0, [0xFF, 0xFB, 0x50, 0xC4]);
  frame[4] = borrowed >> 1;
  frame[5] = (borrowed & 1) << 7;
  // 18 bits, then the length in bits of the first granule on 12 bits.
  final bits = used * 8;
  frame[6] = bits >> 6 & 0x3F;
  frame[7] = (bits & 0x3F) << 2;
  return frame;
}

/// As the files of Al-Husary: MPEG 2, 22.05 kHz, joint stereo, 64 kbit/s, with
/// the « Info » frame that gives the length of the file.
Uint8List fakeFoundationMp3({required int frames, int seed = 1}) {
  final random = Random(seed);
  Uint8List frame() =>
      Uint8List(fakeFoundationFrameSize)..setAll(0, [0xFF, 0xF3, 0x80, 0x64]);
  final info = frame()
    ..setAll(21, ascii.encode('Info'))
    ..[28] = 1;
  ByteData.sublistView(info).setUint32(29, frames);
  final result = BytesBuilder()..add(info);
  for (var i = 0; i < frames; i++) {
    final sound = frame();
    for (var j = 21; j < sound.length; j++) {
      sound[j] = random.nextInt(255);
    }
    result.add(sound);
  }
  return result.takeBytes();
}

const int fakeFoundationFrameSize = 208;
