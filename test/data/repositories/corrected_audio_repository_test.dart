import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/data/datasources/audio_local_data_source.dart';
import 'package:wolof_quran/data/datasources/corrected_audio_data_source.dart';
import 'package:wolof_quran/data/models/downloaded_surah.dart';
import 'package:wolof_quran/data/repositories/corrected_audio_repository_impl.dart';
import 'package:wolof_quran/domain/entities/corrected_surah_audio.dart';
import 'package:wolof_quran/domain/repositories/download_repository.dart';

class _Downloads implements DownloadRepository {
  final Set<int> surahs = {};

  @override
  Future<List<DownloadedSurah>> getDownloadedSurahs(String reciterId) async => [
    for (final surah in surahs)
      DownloadedSurah(
        reciterId: reciterId,
        surahNumber: surah,
        filePath: '',
        isComplete: true,
      ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Audio extends AudioLocalDataSource {
  final Directory root;
  final Set<int> ready = {};

  _Audio(this.root) : super(Dio());

  @override
  Future<String> getSurahAudioPath(String reciterId, int surahNumber) async =>
      p.join(root.path, reciterId, '$surahNumber'.padLeft(3, '0'));

  @override
  bool isReplacementReady(String reciterId, int surahNumber) =>
      ready.contains(surahNumber);
}

void main() {
  late Directory root;
  late _Downloads downloads;
  late _Audio audio;
  late CorrectedAudioRepositoryImpl repository;

  /// Puts one verse of a surah on the phone.
  void file(int surah, String name, int size) {
    downloads.surahs.add(surah);
    File(p.join(root.path, 'imamsarr', '$surah'.padLeft(3, '0'), name))
      ..createSync(recursive: true)
      ..writeAsBytesSync(Uint8List(size));
  }

  Future<List<int>> outdated([String reciter = 'imamsarr']) async => [
    for (final correction in await repository.outdatedSurahs(reciter))
      correction.surahNumber,
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    root = Directory.systemTemp.createTempSync('corrected_audio');
    downloads = _Downloads();
    audio = _Audio(root);
    repository = CorrectedAudioRepositoryImpl(downloads, audio);
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('nothing downloaded, nothing outdated', () async {
    expect(await outdated(), isEmpty);
  });

  test('the size of one verse tells the old files', () async {
    file(17, '017-052.mp3', 454180);
    file(19, '019-087.mp3', 161474);
    file(83, '083-027.mp3', 186875);
    expect(await outdated(), [17, 83]);

    file(83, '083-027.mp3', 175456);
    expect(await outdated(), [17, 83]);

    file(83, '083-027.mp3', 95677);
    expect(await outdated(), [17]);
  });

  test('files named in an unreadable way are old ones', () async {
    file(11, '011-01.mp3', 88663);
    file(83, '027.mp3', 95677);
    expect(await outdated(), [11, 83]);
  });

  test('surah 2 and unknown sizes are left alone', () async {
    // Encoded again with the same audio: another size, nothing to download.
    file(2, '002-001.mp3', 124657);
    // An archive corrected again after the release of the app.
    file(17, '017-052.mp3', 200000);
    expect(await outdated(), isEmpty);
  });

  test('files that wait for the player are not announced again', () async {
    file(17, '017-052.mp3', 454180);
    audio.ready.add(17);
    expect(await outdated(), isEmpty);
  });

  test('only the reciter whose archives were corrected', () async {
    file(17, '017-052.mp3', 454180);
    expect(await outdated('someone'), isEmpty);
  });

  test('remembers the messages closed', () async {
    CorrectedSurahAudio of(int surah) =>
        CorrectedAudioDataSource.correctionOf('imamsarr', surah)!;
    final all = [of(17), of(19), of(83)];
    expect(await repository.dismissedSurahs('imamsarr', all), isEmpty);
    await repository.dismiss('imamsarr', [of(17), of(19)]);
    expect(await repository.dismissedSurahs('imamsarr', all), {17, 19});
    await repository.dismiss('imamsarr', [of(83)]);
    expect(await repository.dismissedSurahs('imamsarr', all), {17, 19, 83});
    expect(await repository.dismissedSurahs('someone', all), isEmpty);
  });

  test('no verse of the current archives has an old size', () {
    final cuts =
        jsonDecode(
              File(
                'docs/quiz/decoupe-wolof/debuts-wolof.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final surahs = cuts['sourates'] as Map<String, dynamic>;
    final corrections = CorrectedAudioDataSource.corrections['imamsarr']!;

    expect(corrections.map((correction) => correction.surahNumber), [
      9, 11, 17, 19, 26, 28, 29, 35, 46, 55, 83, 85, //
    ]);
    for (final correction in corrections) {
      final verse =
          surahs['${correction.surahNumber}']['versets']['${correction.markerAyah}'];
      expect(
        correction.oldSizes,
        isNot(contains(verse['octets'])),
        reason: 'surah ${correction.surahNumber}',
      );
    }
  });
}
