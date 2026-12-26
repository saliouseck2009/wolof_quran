import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/data/datasources/audio_local_data_source.dart';
import 'package:wolof_quran/data/datasources/corrected_audio_data_source.dart';

/// Serves [archive], or fails like a phone offline when it is null.
class _FakeHost implements HttpClientAdapter {
  List<int>? archive;
  int requests = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests++;
    final archive = this.archive;
    if (archive == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return ResponseBody.fromBytes(archive, 200);
  }

  @override
  void close({bool force = false}) {}
}

const _reciter = 'imamsarr';

Uint8List _mp3(int size) {
  final bytes = Uint8List(size);
  bytes.setAll(0, ascii.encode('ID3'));
  return bytes;
}

String _name(int surah, int ayah) =>
    '${'$surah'.padLeft(3, '0')}-${'$ayah'.padLeft(3, '0')}.mp3';

List<int> _zip(Map<String, int> files) {
  final archive = Archive();
  for (final MapEntry(key: name, value: size) in files.entries) {
    archive.addFile(ArchiveFile('folder/$name', size, _mp3(size)));
  }
  return ZipEncoder().encode(archive);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  // 85:20 tells the two versions of the surah apart.
  const surah = 85;
  final oldSize = CorrectedAudioDataSource.correctionOf(
    _reciter,
    surah,
  )!.oldSizes.single;

  late Directory root;
  late _FakeHost host;
  late Set<(String, int)> inPlayer;

  AudioLocalDataSource source() => AudioLocalDataSource(
    Dio()..httpClientAdapter = host,
    isInUse: (reciter, surah) => inPlayer.contains((reciter, surah)),
  );

  Directory folder([String suffix = '']) =>
      Directory(p.join(root.path, 'quran_audio', _reciter, '085$suffix'));

  /// Name and size of the audio files of a folder.
  Map<String, int> audioIn(Directory directory) => {
    for (final file in directory.listSync().whereType<File>())
      if (file.path.endsWith('.mp3')) p.basename(file.path): file.lengthSync(),
  };

  Map<String, int> version({required int marker, int others = 2000}) => {
    for (var ayah = 0; ayah <= quran.getVerseCount(surah); ayah++)
      _name(surah, ayah): ayah == 20 ? marker : others,
  };

  void write(Directory directory, Map<String, int> files) {
    directory.createSync(recursive: true);
    for (final MapEntry(key: name, value: size) in files.entries) {
      File(p.join(directory.path, name)).writeAsBytesSync(_mp3(size));
    }
  }

  /// What a phone that downloaded the surah before the correction holds: one
  /// file too many, and the durations of the old files.
  Future<Map<String, int>> downloadOld(AudioLocalDataSource audio) async {
    final old = {...version(marker: oldSize), _name(surah, 23): 3000};
    host.archive = _zip(old);
    await audio.downloadSurahAudio(_reciter, surah);
    expect(audioIn(folder()), old);
    return old;
  }

  void expectNoLeftovers() {
    for (final suffix in ['.new', '.ready', '.old']) {
      expect(folder(suffix).existsSync(), isFalse, reason: suffix);
    }
    expect(File(p.join(root.path, 'tmp', '085.zip')).existsSync(), isFalse);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    root = Directory.systemTemp.createTempSync('audio_source');
    Directory(p.join(root.path, 'tmp')).createSync();
    host = _FakeHost();
    inPlayer = {};
    messenger.setMockMethodCallHandler(
      pathProvider,
      (call) async => call.method == 'getTemporaryDirectory'
          ? p.join(root.path, 'tmp')
          : root.path,
    );
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(pathProvider, null);
    root.deleteSync(recursive: true);
  });

  test('a first download puts its files in place', () async {
    final audio = source();
    host.archive = _zip(version(marker: 5000));

    await audio.downloadSurahAudio(_reciter, surah);

    expect(audioIn(folder()), version(marker: 5000));
    expect(await audio.isSurahAudioDownloaded(_reciter, surah), isTrue);
    expect(await audio.getAyahAudios(_reciter, surah), hasLength(23));
    expectNoLeftovers();
  });

  test('a first download may be the old version: it can be played', () async {
    final audio = source();
    await downloadOld(audio);
    expect(await audio.isSurahAudioDownloaded(_reciter, surah), isTrue);
  });

  test('a first download that fails leaves nothing', () async {
    final audio = source();

    await expectLater(
      audio.downloadSurahAudio(_reciter, surah),
      throwsA(isA<DioException>()),
    );
    host.archive = _zip({'085.txt': 2000});
    await expectLater(
      audio.downloadSurahAudio(_reciter, surah),
      throwsFormatException,
    );

    expect(folder().existsSync(), isFalse);
    expect(await audio.isSurahAudioDownloaded(_reciter, surah), isFalse);
    expectNoLeftovers();
  });

  test('an update replaces every file, and the durations', () async {
    final audio = source();
    await downloadOld(audio);
    final durations = File(p.join(folder().path, 'durations_v1.json'));
    durations.writeAsStringSync('durations of the old files');

    host.archive = _zip(version(marker: 5000, others: 2500));
    await audio.downloadSurahAudio(_reciter, surah);

    // 085-023.mp3 is gone with the old version.
    expect(audioIn(folder()), version(marker: 5000, others: 2500));
    final cached = jsonDecode(durations.readAsStringSync()) as Map;
    expect(cached['trackFiles'], hasLength(23));
    expect(await audio.isSurahAudioDownloaded(_reciter, surah), isTrue);
    expectNoLeftovers();
  });

  group('the old files stay when the new ones', () {
    final archives = <String, List<int>? Function()>{
      'do not come': () => null,
      'are damaged': () => _zip(version(marker: 5000)).sublist(0, 900),
      'miss a verse': () =>
          _zip(version(marker: 5000)..remove(_name(surah, 7))),
      'are the old version again': () => _zip(version(marker: oldSize)),
    };
    for (final MapEntry(key: name, value: archive) in archives.entries) {
      test(name, () async {
        final audio = source();
        final old = await downloadOld(audio);

        host.archive = archive();
        await expectLater(
          audio.downloadSurahAudio(_reciter, surah),
          throwsA(anything),
        );

        expect(audioIn(folder()), old);
        expect(await audio.isSurahAudioDownloaded(_reciter, surah), isTrue);
        expectNoLeftovers();
      });
    }
  });

  test('the new files wait while the player holds the surah', () async {
    final audio = source();
    final old = await downloadOld(audio);
    inPlayer.add((_reciter, surah));

    host.archive = _zip(version(marker: 5000));
    await audio.downloadSurahAudio(_reciter, surah);
    await audio.applyReadyReplacements();

    expect(audio.isReplacementReady(_reciter, surah), isTrue);
    expect(audioIn(folder()), old);

    inPlayer.clear();
    await audio.applyReadyReplacements();

    expect(audio.isReplacementReady(_reciter, surah), isFalse);
    expect(audioIn(folder()), version(marker: 5000));
    expectNoLeftovers();
  });

  test('files that were waiting are in place at the next launch', () async {
    final audio = source();
    await downloadOld(audio);
    inPlayer.add((_reciter, surah));
    host.archive = _zip(version(marker: 5000));
    await audio.downloadSurahAudio(_reciter, surah);
    inPlayer.clear();

    expect(await source().getAyahAudios(_reciter, surah), hasLength(23));

    expect(audioIn(folder()), version(marker: 5000));
    expectNoLeftovers();
  });

  test(
    'durations read from the old files do not follow the new ones',
    () async {
      final audio = source();
      write(folder(), version(marker: oldSize));
      final durations = File(p.join(folder().path, 'durations_v1.json'));

      // The surah is updated while ffprobe reads the old files.
      const ffmpeg = MethodChannel('flutter.arthenica.com/ffmpeg_kit');
      var replaced = false;
      messenger.setMockMethodCallHandler(ffmpeg, (call) async {
        if (!replaced) {
          replaced = true;
          write(folder(), version(marker: 5000));
          durations.writeAsStringSync('durations of the new files');
        }
        throw MissingPluginException();
      });
      addTearDown(() => messenger.setMockMethodCallHandler(ffmpeg, null));
      await audio.warmUpAyahDurations(_reciter, surah);

      expect(replaced, isTrue);
      expect(durations.readAsStringSync(), 'durations of the new files');
    },
  );

  test('a surah deleted while files wait does not come back', () async {
    final audio = source();
    await downloadOld(audio);
    inPlayer.add((_reciter, surah));
    host.archive = _zip(version(marker: 5000));
    await audio.downloadSurahAudio(_reciter, surah);

    await audio.deleteSurahAudio(_reciter, surah);
    inPlayer.clear();
    await audio.applyReadyReplacements();

    expect(folder().existsSync(), isFalse);
    expectNoLeftovers();
  });

  group('an app killed', () {
    final old = version(marker: 6000);
    final fresh = version(marker: 5000);

    test('between the two renames gets the new files', () async {
      write(folder('.old'), old);
      write(folder('.ready'), fresh);
      await source().finishInterruptedReplacements();
      expect(audioIn(folder()), fresh);
      expectNoLeftovers();
    });

    test('before the old files are deleted keeps the new ones', () async {
      write(folder(), fresh);
      write(folder('.old'), old);
      await source().finishInterruptedReplacements();
      expect(audioIn(folder()), fresh);
      expectNoLeftovers();
    });

    test('with only the old files left aside gets them back', () async {
      write(folder('.old'), old);
      await source().finishInterruptedReplacements();
      expect(audioIn(folder()), old);
      expectNoLeftovers();
    });

    test('while preparing the new files keeps the old ones', () async {
      write(folder(), old);
      write(folder('.new'), {_name(surah, 1): 2000});
      await source().finishInterruptedReplacements();
      expect(audioIn(folder()), old);
      expectNoLeftovers();
    });
  });
}
