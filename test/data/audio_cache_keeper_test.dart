import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/services/verse_completion.dart';
import 'package:wolof_quran/data/datasources/audio_cache_keeper.dart';
import 'package:wolof_quran/data/datasources/audio_local_data_source.dart';
import 'package:wolof_quran/data/datasources/joined_audio_data_source.dart';
import 'package:wolof_quran/data/datasources/surah_files_store.dart';
import 'package:wolof_quran/data/datasources/wolof_only_audio_data_source.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';

const _kb = 1000;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory root;
  late AudioLocalDataSource audio;
  late AudioCacheKeeper keeper;
  late StreamController<VerseCompletedEvent> verses;
  late StreamController<bool> stops;
  final held = <(String, int)>{};
  final coming = <(String, int)>{};
  var comingBytes = 0;

  String folderOf(String id, int surah) => p.join(
    root.path,
    AudioLocalDataSource.folderName,
    id,
    '$surah'.padLeft(3, '0'),
  );
  File heardFile() => File(
    p.join(root.path, AudioLocalDataSource.folderName, 'last_heard.json'),
  );

  setUp(() async {
    // The size of the test files: 1 MB holds two surahs of 400 KB.
    SharedPreferences.setMockInitialValues({AudioCacheKeeper.limitKey: 1});
    root = Directory.systemTemp.createTempSync('cache');
    messenger.setMockMethodCallHandler(pathProvider, (call) async => root.path);
    held.clear();
    coming.clear();
    comingBytes = 0;
    audio = AudioLocalDataSource(Dio());
    verses = StreamController.broadcast(sync: true);
    stops = StreamController.broadcast(sync: true);
    keeper = AudioCacheKeeper(
      audio: audio,
      joined: JoinedAudioDataSource(),
      wolofOnly: WolofOnlyAudioDataSource(),
      prefs: await SharedPreferences.getInstance(),
      isHeld: (id, surah) => id == null
          ? held.any((entry) => entry.$2 == surah)
          : held.contains((id, surah)),
      isComing: (id, surah) => coming.contains((id, surah)),
      comingBytes: () => comingBytes,
      stopComing: (isNeeded) {
        coming.removeWhere((entry) => !isNeeded(entry.$1, entry.$2));
        comingBytes = 0;
      },
    )..follow(verses: verses.stream, isStopped: stops.stream);
  });

  tearDown(() async {
    await keeper.dispose();
    messenger.setMockMethodCallHandler(pathProvider, null);
    root.deleteSync(recursive: true);
  });

  /// A whole surah of 400 KB, last changed [hoursAgo].
  Future<void> put(
    String id,
    int surah, {
    int bytes = 400 * _kb,
    Set<String> keepFor = const {},
    int hoursAgo = 0,
  }) async {
    final folder = Directory(folderOf(id, surah))..createSync(recursive: true);
    final count = quran.getVerseCount(surah);
    for (var ayah = 1; ayah <= count; ayah++) {
      File(
        p.join(folder.path, SurahFilesStore.fileName(surah, ayah)),
      ).writeAsBytesSync(Uint8List(bytes ~/ count));
    }
    await SurahFilesStore.describe(
      folder.path,
      surah,
      source: 'x',
      keepFor: keepFor,
    );
    File(
      p.join(folder.path, SurahFilesStore.manifestName),
    ).setLastModifiedSync(DateTime.now().subtract(Duration(hours: hoursAgo)));
  }

  void putMade(
    String folder,
    String id,
    int surah, {
    int bytes = 400 * _kb,
    int hoursAgo = 0,
  }) {
    final file = File(
      p.join(root.path, folder, id, '$surah'.padLeft(3, '0'), 'a.mp3'),
    )..createSync(recursive: true);
    file
      ..writeAsBytesSync(Uint8List(bytes))
      ..setLastModifiedSync(DateTime.now().subtract(Duration(hours: hoursAgo)));
  }

  bool isThere(String id, int surah) =>
      File(p.join(folderOf(id, surah), 'manifest.json')).existsSync();
  bool isMade(String folder, String id, int surah) => Directory(
    p.join(root.path, folder, id, '$surah'.padLeft(3, '0')),
  ).existsSync();

  Future<void> hear(
    String id,
    int surah, {
    int ayah = 1,
    AudioMode mode = AudioMode.arabicAndWolof,
  }) async {
    verses.add(
      VerseCompletedEvent(
        surah: surah,
        ayah: ayah,
        reciterId: id,
        playbackRevision: 1,
        mode: mode,
      ),
    );
    await keeper.usedBytes(); // Behind the write.
  }

  test('counts what the app took by itself, and nothing chosen', () async {
    await put(imamSarrId, 112);
    await put(imamSarrId, 113, keepFor: {imamSarrId});
    putMade(joinedFolder, 'basfar', 112, bytes: 100 * _kb);
    putMade(wolofOnlyFolder, imamSarrId, 112, bytes: 50 * _kb);
    // An older download has no manifest.
    File(p.join(folderOf(imamSarrId, 114), '114-001.mp3'))
      ..createSync(recursive: true)
      ..writeAsBytesSync(Uint8List(5000 * _kb));
    expect(await keeper.usedBytes(), 550 * _kb);

    await keeper.clear();
    expect(await keeper.usedBytes(), 0);
    expect(isThere(imamSarrId, 113), isTrue);
    expect(
      File(p.join(folderOf(imamSarrId, 114), '114-001.mp3')).existsSync(),
      isTrue,
    );
    expect(Directory(folderOf(imamSarrId, 112)).existsSync(), isFalse);
  });

  test('files made again without a connection go first, then what was heard '
      'the longest ago', () async {
    await put(imamSarrId, 112, hoursAgo: 9);
    await put(imamSarrId, 113, hoursAgo: 8);
    putMade(joinedFolder, 'basfar', 114, bytes: 200 * _kb);
    await keeper.makeRoom();
    expect(await keeper.usedBytes(), 1000 * _kb); // Just fits.

    Future<void> need(int kilobytes) => keeper.makeRoomFor(
      reciterId: imamSarrId,
      surah: 1,
      mode: AudioMode.arabicAndWolof,
      missingBytes: kilobytes * _kb,
      isWhole: true,
    );
    await need(100);
    expect(isMade(joinedFolder, 'basfar', 114), isFalse);
    expect(isThere(imamSarrId, 112), isTrue);

    // The oldest on the phone, but heard just now.
    await hear(imamSarrId, 112);
    await need(300);
    expect(isThere(imamSarrId, 112), isTrue);
    expect(isThere(imamSarrId, 113), isFalse);
  });

  test('the date is kept after a launch', () async {
    await put(imamSarrId, 112, hoursAgo: 9);
    await put(imamSarrId, 113, hoursAgo: 8);
    await hear(imamSarrId, 112);
    final relaunched = AudioCacheKeeper(
      audio: AudioLocalDataSource(Dio()),
      joined: JoinedAudioDataSource(),
      wolofOnly: WolofOnlyAudioDataSource(),
      prefs: await SharedPreferences.getInstance(),
      isHeld: (_, _) => false,
      isComing: (_, _) => false,
      comingBytes: () => 300 * _kb,
      stopComing: (_) {},
    );
    await relaunched.makeRoom();
    expect(isThere(imamSarrId, 112), isTrue);
    expect(isThere(imamSarrId, 113), isFalse);
  });

  test('both voices of a verse are heard', () async {
    await hear('basfar', 112);
    expect((jsonDecode(heardFile().readAsStringSync()) as Map).keys, {
      'basfar/112',
      '$wolofArchiveId/112',
    });
  });

  test('one date for a whole listening', () async {
    await hear(imamSarrId, 112);
    heardFile().deleteSync();
    for (var ayah = 2; ayah <= 4; ayah++) {
      await hear(imamSarrId, 112, ayah: ayah);
    }
    expect(heardFile().existsSync(), isFalse);

    stops.add(true);
    await hear(imamSarrId, 112);
    expect(heardFile().existsSync(), isTrue);
  });

  test('a date that cannot be written stops nothing', () async {
    heardFile().parent.createSync(recursive: true);
    Directory('${heardFile().path}.part').createSync();
    await hear(imamSarrId, 112);
    expect(heardFile().existsSync(), isFalse);
    expect(await keeper.usedBytes(), 0);
  });

  test('what is heard, opened or coming stays', () async {
    for (final surah in [111, 112, 113, 114]) {
      await put(imamSarrId, surah);
    }
    held.add((imamSarrId, 111));
    coming.add((imamSarrId, 112));
    keeper.hold([imamSarrId], 113);
    await keeper.clear();
    expect(
      [
        for (final surah in [111, 112, 113, 114]) isThere(imamSarrId, surah),
      ],
      [true, true, true, false],
    );

    keeper.release([imamSarrId], 113);
    await keeper.clear();
    expect(isThere(imamSarrId, 113), isFalse);
  });

  test('the Wolof stays while any reciter is heard with it', () async {
    await put(wolofArchiveId, 112);
    putMade(joinedFolder, 'basfar', 112);
    held.add(('basfar', 112));
    await keeper.clear();
    expect(isThere(wolofArchiveId, 112), isTrue);
    expect(isMade(joinedFolder, 'basfar', 112), isTrue);
  });

  test('a reciter kept with his Wolof is still there once emptied', () async {
    await put('basfar', 112, keepFor: {'basfar'});
    await put(wolofArchiveId, 112, keepFor: {'basfar'});
    await put('autre', 112);
    await keeper.clear();
    expect(isThere('basfar', 112), isTrue);
    expect(isThere(wolofArchiveId, 112), isTrue);
    expect(isThere('autre', 112), isFalse);
  });

  test('a surah chosen while it was about to be deleted stays', () async {
    await put(imamSarrId, 112);
    // Asked for together: the choice is written first.
    final chosen = audio.files.updateKeepFor(
      imamSarrId,
      112,
      (_) => {imamSarrId},
    );
    final deleted = audio.files.deleteFetched(
      imamSarrId,
      112,
      unless: () => false,
    );
    await chosen;
    expect(await deleted, isFalse);
    expect(isThere(imamSarrId, 112), isTrue);
  });

  test(
    'a surah above the size plays alone, and goes at the next one',
    () async {
      await put(imamSarrId, 113);
      keeper.hold([imamSarrId], 112);
      await keeper.makeRoomFor(
        reciterId: imamSarrId,
        surah: 112,
        mode: AudioMode.arabicAndWolof,
        missingBytes: 3000 * _kb,
        isWhole: true,
      );
      expect(isThere(imamSarrId, 113), isFalse);
      await put(imamSarrId, 112, bytes: 3000 * _kb);
      await keeper.makeRoom();
      expect(isThere(imamSarrId, 112), isTrue);

      keeper
        ..release([imamSarrId], 112)
        ..hold([imamSarrId], 113);
      await keeper.makeRoomFor(
        reciterId: imamSarrId,
        surah: 113,
        mode: AudioMode.arabicAndWolof,
        missingBytes: 100 * _kb,
        isWhole: true,
      );
      expect(isThere(imamSarrId, 112), isFalse);
    },
  );

  test('two voices put together count for their files too', () async {
    await put(imamSarrId, 114, bytes: 300 * _kb, hoursAgo: 1);
    keeper.hold(['basfar', wolofArchiveId], 112);
    Future<void> need(AudioMode mode) => keeper.makeRoomFor(
      reciterId: 'basfar',
      surah: 112,
      mode: mode,
      missingBytes: 400 * _kb,
      isWhole: true,
    );
    await need(AudioMode.arabicOnly);
    expect(isThere(imamSarrId, 114), isTrue);
    await need(AudioMode.arabicAndWolof);
    expect(isThere(imamSarrId, 114), isFalse);
  });

  test(
    'surahs left while they come are given up when there is no room',
    () async {
      await put(imamSarrId, 111, hoursAgo: 2);
      await put(imamSarrId, 112, hoursAgo: 1);
      coming.addAll([(imamSarrId, 111), (imamSarrId, 112)]);
      comingBytes = 100 * _kb;
      keeper.hold([imamSarrId], 113);
      Future<void> need(int kilobytes) => keeper.makeRoomFor(
        reciterId: imamSarrId,
        surah: 113,
        mode: AudioMode.arabicAndWolof,
        missingBytes: kilobytes * _kb,
        isWhole: true,
      );
      await need(100);
      expect(coming, hasLength(2));
      await need(500);
      expect(coming, isEmpty);
      expect(isThere(imamSarrId, 111), isFalse);
      expect(isThere(imamSarrId, 112), isTrue);
    },
  );

  test('a smaller size makes room at once', () async {
    await keeper.setLimitMegabytes(300);
    for (final surah in [112, 113, 114]) {
      await put(imamSarrId, surah, hoursAgo: 120 - surah);
    }
    await keeper.makeRoom();
    expect(isThere(imamSarrId, 112), isTrue);
    await keeper.setLimitMegabytes(1);
    expect(isThere(imamSarrId, 112), isFalse);
    expect(isThere(imamSarrId, 113), isTrue);
    expect(keeper.limitMegabytes, 1);
  });
}
