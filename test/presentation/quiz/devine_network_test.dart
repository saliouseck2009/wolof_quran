import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_cache.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_client.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_download_queue.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_audio_verse_source.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_devine_local_data_source.dart';
import 'package:wolof_quran/data/repositories/quiz/devine_repository_impl.dart';
import 'package:wolof_quran/domain/usecases/quiz/start_devine_usecase.dart';
import 'package:wolof_quran/presentation/views/quiz/devine_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_text_styles.dart';
import 'package:wolof_quran/service_locator.dart';

import '../../data/datasources/quiz/quiz_audio_download_queue_test.dart'
    show FakeNetwork;
import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';

/// A CDN that never answers: a very slow network.
class _SilentAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => Completer<ResponseBody>().future;

  @override
  void close({bool force = false}) {}
}

/// Recette D3, network: the first listening series must start within
/// 10 s or offer reading; without network the offer comes at once.
void main() {
  for (final (name, connection) in [
    ('slow network', ConnectivityResult.mobile),
    ('airplane mode', ConnectivityResult.none),
  ]) {
    testWidgets('Devine, $name: reading is offered (after 10 s online, at '
        'once offline) and the series goes on in reading', (tester) async {
      late QuizGameHarness harness;
      late Directory directory;
      final network = FakeNetwork()..value = [connection];
      await tester.runAsync(() async {
        harness = await QuizGameHarness.create(
          packIds: ['regles', 'textes', 'recits', 'devine', 'audio'],
        );
        directory = await Directory.systemTemp.createTemp('devine_network');
      });
      addTearDown(
        () => tester.runAsync(() async {
          await harness.dispose();
          await directory.delete(recursive: true);
        }),
      );
      await locator.reset();
      addTearDown(locator.reset);
      final cache = QuizAudioCache(
        database: harness.database.db,
        directory: directory,
      );
      final source = QuizAudioVerseSource(
        client: QuizAudioDownloadClient(
          dio: Dio()..httpClientAdapter = _SilentAdapter(),
        ),
        cache: cache,
        reciterId: 'basfar',
        bitrateKbps: 32,
        primaryUrl: 'https://everyayah.test/{SSSAAA}.mp3',
        fallbackUrl: 'https://islamic.test/{N}.mp3',
        expectedBytes: const {},
      );
      final downloads = <String>[];
      locator
        ..registerSingleton<QuizAudioCache>(cache)
        ..registerSingleton<QuizAudioVerseSource>(source)
        ..registerSingleton<QuizAudioDownloadQueue>(
          QuizAudioDownloadQueue(
            database: harness.database.db,
            network: network,
            downloadVerse: (key) async {
              downloads.add(key.value);
              return await source.verse(key.surah, key.ayah) != null;
            },
          ),
        )
        ..registerSingletonAsync<QuizDevineLocalDataSource>(
          () async => QuizDevineLocalDataSource(harness.database.db),
        )
        ..registerSingleton<StartDevineUseCase>(
          StartDevineUseCase(
            devine: DevineRepositoryImpl(harness.dist.store),
            rules: harness.rules,
            texts: harness.services.textsRepository,
            progress: harness.progress,
            clock: harness.clock,
            random: Random(5),
          ),
        );

      await tester.pumpWidget(
        MaterialApp(home: DevinePage(services: harness.services)),
      );
      await pumpUntilFound(tester, find.text('Écouter'));
      await tester.tap(find.text('Écouter'));
      await pumpUntilFound(tester, find.text('Je prépare ta partie…'));
      if (connection != ConnectivityResult.none) {
        expect(find.text('Continuer en lecture ?'), findsNothing);
        await tester.pump(const Duration(seconds: 9));
        expect(find.text('Continuer en lecture ?'), findsNothing);
        await tester.pump(const Duration(seconds: 2));
      }
      await pumpUntilFound(tester, find.text('Continuer en lecture ?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer en lecture'));
      await pumpUntilFound(
        tester,
        find.text(frenchSpaces('De quelle sourate vient cet extrait ?')),
      );
      expect(find.text('NIVEAU FACILE · 1 / 10'), findsOneWidget);
      if (connection == ConnectivityResult.none) {
        expect(downloads, isEmpty, reason: 'nothing is fetched offline');
      } else {
        expect(downloads, isNotEmpty);
      }
    });
  }
}
