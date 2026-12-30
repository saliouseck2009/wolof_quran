import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/services/tafsir_verse_player.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('wolof'));
  tearDown(() => folder.deleteSync(recursive: true));

  AyahAudio verse(String id, String name) {
    final file = File('${folder.path}/$name')..writeAsStringSync('x');
    return AyahAudio(
      surahNumber: 65,
      ayahNumber: 1,
      reciterId: id,
      localPath: file.path,
      duration: const Duration(seconds: 3),
    );
  }

  test('the Wolof of the imam is asked for without its Arabic', () async {
    final asked = <(String, AudioMode)>[];
    final found = await findWolofOfVerse(
      1,
      filesOf: (id, mode) async {
        asked.add((id, mode));
        return id == imamSarrId ? [verse(id, 'cut.mp3')] : const [];
      },
    );

    expect(found?.path, endsWith('cut.mp3'));
    expect(asked.map((a) => a.$2).toSet(), {AudioMode.wolofOnly});
  });

  test('an archive of Wolof alone comes first', () async {
    final found = await findWolofOfVerse(
      1,
      filesOf: (id, _) async => [verse(id, '$id.mp3')],
    );
    expect(found?.path, endsWith('$wolofArchiveId.mp3'));
  });

  test('nothing on the phone: no Wolof', () async {
    expect(
      await findWolofOfVerse(1, filesOf: (_, _) async => const []),
      isNull,
    );
  });
}
