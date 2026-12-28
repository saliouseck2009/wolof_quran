import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wolof_quran/core/utils/mp3_joint.dart';
import 'package:wolof_quran/core/utils/mp3_sound.dart';
import 'package:wolof_quran/data/datasources/joined_audio_data_source.dart';
import 'package:wolof_quran/data/models/audio_catalog_json.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';

import '../support/fake_mp3.dart';

/// The voices in stereo of Quran Foundation, followed by the Wolof of the
/// archive that everyone already has.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late JoinedAudioDataSource joined;

  setUp(() {
    root = Directory.systemTemp.createTempSync('joined_foundation');
    joined = JoinedAudioDataSource(temporary: () async => root);
  });
  tearDown(() => root.deleteSync(recursive: true));

  final wolof = Uint8List.sublistView(
    fakeMp3(frames: 20, borrowed: 0),
    fakeMp3FrameSize,
  );
  // Not silent, for the volume to change something.
  for (var at = 9; at < wolof.length; at += fakeMp3FrameSize) {
    wolof[at] = 0x80;
  }

  AyahAudio verse(String id, int surah, int ayah, Uint8List bytes) {
    final name = [surah, ayah].map((n) => '$n'.padLeft(3, '0')).join('-');
    final file = File(p.join(root.path, id, '$name.mp3'))
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    return AyahAudio(
      surahNumber: surah,
      ayahNumber: ayah,
      reciterId: id,
      localPath: file.path,
      duration: const Duration(seconds: 2),
    );
  }

  Future<AyahAudio> join(
    String id,
    Uint8List recitation, {
    int surah = 78,
    int ayah = 1,
    int gain = 0,
  }) async => (await joined.joined(
    [verse(id, surah, ayah, recitation)],
    [verse(wolofArchiveFor(id), surah, ayah, wolof)],
    version: '1+1',
    wolofGain: gain,
  )).single;

  test('the five voices share the Wolof of the archive already online', () {
    for (final id in [
      'minshawi',
      'abdulbasit',
      'alafasy',
      'sudais',
      'shuraym',
    ]) {
      expect(isFoundationVoice(id), isTrue);
      expect(wolofArchiveFor(id), wolofArchiveId);
    }
    expect(wolofArchiveFor('husary'), 'wolof-imamsarr-22k');
    expect(wolofArchiveIds, {wolofArchiveId, 'wolof-imamsarr-22k'});
  });

  test('the Wolof follows a verse, whatever its bit rate', () async {
    for (final (index, file) in [
      fakeStereoMp3([128, 128, 128]),
      fakeStereoMp3([192, 192, 192]),
      fakeStereoMp3([128, 192, 160]),
    ].indexed) {
      final audio = await join('alafasy', file, ayah: index + 1);
      final sound = Mp3Sound.read(File(audio.localPath).readAsBytesSync());
      expect(sound.frameSizes, hasLength(3 + 12 + 20));
      expect(audio.duration, const Duration(seconds: 4) + Mp3Joint.rest);
    }
  });

  test('a change of volume makes the files again', () async {
    final recitation = fakeStereoMp3([128, 128, 128]);
    final before = File(
      (await join('sudais', recitation)).localPath,
    ).readAsBytesSync();
    final after = File(
      (await join('sudais', recitation, gain: -3)).localPath,
    ).readAsBytesSync();
    expect(after, hasLength(before.length));
    expect(after, isNot(before));
  });

  test(
    'the three verses of Ash-Shuraym with fewer samples have theirs',
    () async {
      for (final (surah, ayah) in [(78, 40), (91, 14), (91, 15)]) {
        final recitation = fakeFoundationMp3(frames: 9);
        final audio = await join(
          'shuraym',
          recitation,
          surah: surah,
          ayah: ayah,
        );
        final sound = Mp3Sound.read(File(audio.localPath).readAsBytesSync());
        expect(sound.format, (rate: 22050, isMono: false, kbps: 64));
        expect(sound.frameSizes.length, greaterThan(9 + 150));
        expect(audio.duration, const Duration(seconds: 4) + Mp3Joint.rest);
      }
    },
  );

  test(
    'a verse no Wolof can follow is heard alone, as long as it is',
    () async {
      final audio = await join('shuraym', fakeFoundationMp3(frames: 9));
      expect(File(audio.localPath).lengthSync(), 9 * fakeFoundationFrameSize);
      expect(audio.duration, const Duration(seconds: 2));
    },
  );

  test('the catalogue gives the volume of the Wolof, within limits', () {
    final archive = archivesFromJson([
      {
        'id': 'sudais',
        'name': 'As-Sudais',
        'content': 'arabic',
        'layout': 'foundation',
        'verseUrl':
            'https://verses.quran.foundation/Sudais/mp3/{surah}{ayah}.mp3',
        'surahs': {
          '1': {'bytes': 9, 'version': 1, 'wolofGain': -2},
          '2': {'bytes': 9, 'version': 1, 'wolofGain': -90},
          '3': {'bytes': 9, 'version': 1, 'wolofGain': 90},
          '4': {'bytes': 9, 'version': 1, 'wolofGain': 'x'},
          '5': {'bytes': 9, 'version': 1},
        },
      },
    ]).single;
    expect(archive.wolofGains, {1: -2, 2: -6, 3: 1});
    expect(archive.surahs, hasLength(5));
  });
}
