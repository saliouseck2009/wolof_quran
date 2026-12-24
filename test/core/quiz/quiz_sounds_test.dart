import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/quiz/quiz_motion.dart';
import 'package:wolof_quran/core/quiz/quiz_sounds.dart';

import '../../support/quiz/sound_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the app plays each sound', () async {
    final log = logQuizSounds();
    final sounds = QuizSounds(isReciting: () => false);
    for (final sound in QuizSound.values) {
      await sounds.play(sound);
    }
    await sounds.stop();
    expect(log, ['right', 'wrong', 'medal', 'stop']);
  });

  test('nothing plays over a recitation, then the sounds come back', () async {
    final log = logQuizSounds();
    var reciting = true;
    final sounds = QuizSounds(isReciting: () => reciting);
    await sounds.play(QuizSound.right);
    expect(log, isEmpty);
    reciting = false;
    await sounds.play(QuizSound.right);
    expect(log, ['right']);
  });

  test('a phone that cannot play them never disturbs a game', () async {
    final sounds = QuizSounds(isReciting: () => false);
    await sounds.play(QuizSound.right);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          QuizSounds.channel,
          (_) async => throw PlatformException(code: 'asset'),
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(QuizSounds.channel, null),
    );
    await sounds.play(QuizSound.right);
    await sounds.stop();
  });

  // The system sounds of iOS take uncompressed files only.
  test('the files are in the app, short, as plain 16-bit sound', () async {
    for (final sound in QuizSound.values) {
      final file = await rootBundle.load(sound.asset);
      String word(int at) => String.fromCharCodes([
        for (var i = 0; i < 4; i++) file.getUint8(at + i),
      ]);
      expect(word(0), 'RIFF');
      expect(word(8), 'WAVE');
      expect(file.getUint16(20, Endian.little), 1, reason: 'PCM');
      expect(file.getUint16(34, Endian.little), 16);
      final bytesPerSecond = file.getUint32(28, Endian.little);
      final length = Duration(
        milliseconds: (file.lengthInBytes - 44) * 1000 ~/ bytesPerSecond,
      );
      expect(
        length,
        lessThanOrEqualTo(
          sound == QuizSound.medal
              ? QuizMotion.medal
              : const Duration(milliseconds: 500),
        ),
      );
    }
  });
}
