import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/services/verse_completion.dart';
import 'package:wolof_quran/data/datasources/audio_data_source.dart';
import 'package:wolof_quran/data/datasources/backup/backup_contents.dart';
import 'package:wolof_quran/data/datasources/reciter_local_data_source.dart';
import 'package:wolof_quran/data/datasources/wolof_only_audio_data_source.dart';
import 'package:wolof_quran/data/repositories/audio_repository_impl.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';

import '../../support/fake_mp3.dart';

const _reciter = 'imamsarr';

/// A fake verse of 100 frames lasts 2612 ms.
const _length = 2612;

class _WholeFiles implements AudioDataSource {
  _WholeFiles(this.audios);

  List<AyahAudio> audios;
  final deleted = <int>[];

  @override
  Future<List<AyahAudio>> getAyahAudios(String reciterId, int surah) async =>
      audios;

  @override
  Future<void> deleteSurahAudio(String reciterId, int surah) async =>
      deleted.add(surah);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late Directory temporary;
  late Map<String, dynamic> cuts;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('wolof_only');
    temporary = Directory(p.join(root.path, 'temporary'));
    cuts = {
      'schema': 1,
      'version': 'a',
      'surahs': {
        '1': [
          [_length, 1000],
          [_length, 500, 900, 1500],
          [_length + 500, 1000], // measured on another recording
        ],
      },
    };
  });

  tearDown(() => root.deleteSync(recursive: true));

  WolofOnlyAudioDataSource source() => WolofOnlyAudioDataSource(
    loadAsset: (_) async => jsonEncode(cuts),
    temporary: () async => temporary,
  );

  AyahAudio verse(int ayah, {List<int>? bytes, String reciter = _reciter}) {
    final file = File(
      p.join(root.path, 'whole', '001-${'$ayah'.padLeft(3, '0')}.mp3'),
    )..createSync(recursive: true);
    file.writeAsBytesSync(bytes ?? fakeMp3(seed: ayah));
    return AyahAudio(
      surahNumber: 1,
      ayahNumber: ayah,
      reciterId: reciter,
      localPath: file.path,
      duration: const Duration(milliseconds: _length),
    );
  }

  String wolofPath(int ayah) => p.join(
    temporary.path,
    wolofOnlyFolder,
    _reciter,
    '001',
    '001-${'$ayah'.padLeft(3, '0')}.mp3',
  );

  test('one shorter file per verse, without the introduction', () async {
    final whole = [verse(0), verse(1), verse(2)];
    final wolof = await source().wolofOnly(whole);

    expect([for (final audio in wolof) audio.ayahNumber], [1, 2]);
    expect(
      [for (final audio in wolof) audio.localPath],
      [wolofPath(1), wolofPath(2)],
    );
    expect(wolof[0].duration!.inMilliseconds, closeTo(_length - 1000, 40));
    expect(
      wolof[1].duration!.inMilliseconds,
      closeTo(400 + _length - 1500, 80),
    );
    for (final (index, audio) in wolof.indexed) {
      expect(
        File(audio.localPath).lengthSync(),
        lessThan(File(whole[index + 1].localPath).lengthSync()),
      );
    }
  });

  test('keeps the whole verse when it is not the file that was measured, '
      'or cannot be read', () async {
    final whole = [
      verse(3),
      verse(1, bytes: Uint8List(5000)),
      verse(4), // no cut
    ];
    final wolof = await source().wolofOnly(whole);
    expect(
      [for (final audio in wolof) audio.localPath],
      [for (final audio in whole) audio.localPath],
    );
    expect(wolof[0].duration!.inMilliseconds, _length);
    expect(wolof[1].duration, whole[1].duration);
  });

  test('makes the files once, and again when one is missing or the source '
      'changed', () async {
    final whole = [verse(1), verse(2)];
    await source().wolofOnly(whole);
    final past = DateTime(2020);
    void age() {
      for (final ayah in [1, 2]) {
        File(wolofPath(ayah)).setLastModifiedSync(past);
      }
    }

    bool isNew(int ayah) =>
        File(wolofPath(ayah)).lastModifiedSync().isAfter(past);

    age();
    final again = await source().wolofOnly(whole);
    expect([isNew(1), isNew(2)], [false, false]);
    expect(again[0].duration!.inMilliseconds, closeTo(_length - 1000, 40));

    // The phone made room.
    File(wolofPath(2)).deleteSync();
    await source().wolofOnly(whole);
    expect([isNew(1), isNew(2)], [false, true]);

    // A corrected audio took the place of the first verse.
    age();
    verse(1, bytes: fakeMp3(seed: 9, frames: 102));
    await source().wolofOnly(whole);
    expect([isNew(1), isNew(2)], [true, false]);

    // The app came with other cuts.
    age();
    cuts['version'] = 'b';
    await source().wolofOnly(whole);
    expect([isNew(1), isNew(2)], [true, true]);
  });

  test('two requests at once give the same files', () async {
    final whole = [verse(1), verse(2)];
    final files = source();
    final [first, second] = await Future.wait([
      files.wolofOnly(whole),
      files.wolofOnly(whole),
    ]);
    expect(
      [for (final audio in first) audio.localPath],
      [for (final audio in second) audio.localPath],
    );
    expect(
      temporary
          .listSync(recursive: true)
          .where((file) => file.path.endsWith('.part')),
      isEmpty,
    );
  });

  group('the audio repository', () {
    late _WholeFiles whole;
    late ReciterLocalDataSource reciters;
    late AudioRepositoryImpl repository;

    setUp(() {
      whole = _WholeFiles([verse(0), verse(1), verse(2)]);
      reciters = ReciterLocalDataSource();
      repository = AudioRepositoryImpl(
        whole,
        reciters: reciters,
        wolofOnlyDataSource: source(),
      );
    });

    test('gives the audio as it is, unless Wolof only was chosen', () async {
      expect(await repository.getAyahAudios(_reciter, 1), whole.audios);
      expect(temporary.existsSync(), isFalse);

      await reciters.setMode(_reciter, AudioMode.wolofOnly);
      final wolof = await repository.getAyahAudios(_reciter, 1);
      expect(
        [for (final audio in wolof) audio.localPath],
        [wolofPath(1), wolofPath(2)],
      );

      await reciters.setMode(_reciter, AudioMode.arabicAndWolof);
      expect(await repository.getAyahAudios(_reciter, 1), whole.audios);
    });

    test('gives the whole verses when the files cannot be made', () async {
      await reciters.setMode(_reciter, AudioMode.wolofOnly);
      // A file where the folder should be.
      temporary.createSync();
      File(p.join(temporary.path, wolofOnlyFolder)).createSync();
      expect(await repository.getAyahAudios(_reciter, 1), whole.audios);
    });

    test('deletes both kinds of files', () async {
      await reciters.setMode(_reciter, AudioMode.wolofOnly);
      await repository.getAyahAudios(_reciter, 1);
      expect(File(wolofPath(1)).existsSync(), isTrue);

      await repository.deleteSurahAudio(_reciter, 1);
      expect(whole.deleted, [1]);
      expect(File(wolofPath(1)).parent.existsSync(), isFalse);
    });
  });

  group('the choice', () {
    Future<AudioMode> mode([String id = _reciter]) =>
        ReciterLocalDataSource().modeOf(id);

    test('is off by default, and kept', () async {
      expect(await mode(), AudioMode.arabicAndWolof);
      await ReciterLocalDataSource().setMode(_reciter, AudioMode.wolofOnly);
      expect(await mode(), AudioMode.wolofOnly);
      await ReciterLocalDataSource().setMode(
        _reciter,
        AudioMode.arabicAndWolof,
      );
      expect(await mode(), AudioMode.arabicAndWolof);
    });

    test('is never on for a reciter without cuts', () async {
      await ReciterLocalDataSource().setMode('other', AudioMode.wolofOnly);
      expect(await mode('other'), isNot(AudioMode.wolofOnly));
    });

    test('is in the backup', () async {
      await ReciterLocalDataSource().setMode(_reciter, AudioMode.wolofOnly);
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      expect(keys, isNotEmpty);
      expect(BackupContents.settings.keys, containsAll(keys));
    });

    test('is offered by the reciter', () async {
      final [reciter] = await ReciterLocalDataSource().getReciters();
      expect(reciter.modes, [AudioMode.arabicAndWolof, AudioMode.wolofOnly]);
    });
  });

  test('the cuts of the app cover the whole Quran', () async {
    final json = jsonDecode(
      await rootBundle.loadString('assets/audio/wolof_cuts_imamsarr.json'),
    );
    final surahs = json['surahs'] as Map<String, dynamic>;
    expect(surahs, hasLength(114));
    var several = 0;
    for (var surah = 1; surah <= 114; surah++) {
      final verses = surahs['$surah'] as List;
      expect(verses, hasLength(quran.getVerseCount(surah)), reason: '$surah');
      for (final (index, verse) in verses.indexed) {
        final [duration as int, ...times] = verse as List;
        final reason = '$surah:${index + 1}';
        expect(times.length.isOdd, isTrue, reason: reason);
        expect(times, orderedEquals([...times]..sort()), reason: reason);
        expect(times.last, lessThan(duration - 300), reason: reason);
        if (times.length > 1) several++;
      }
    }
    expect(several, 8);
  });
}
