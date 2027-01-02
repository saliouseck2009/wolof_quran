import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/services/verse_completion.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_listening_local_data_source.dart';
import 'package:wolof_quran/data/repositories/quiz/epreuve_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_texts_repository_impl.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/entities/quiz/listening_passage.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/after_listening_usecases.dart';

import '../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness harness;
  late QuizListeningLocalDataSource passages;
  late EpreuveRepositoryImpl epreuve;
  var enabled = true;

  AfterListeningTracker tracker() => AfterListeningTracker(
    passages: passages,
    epreuve: epreuve,
    rules: harness.rules,
    clock: harness.clock,
    isEnabled: () async => enabled,
    random: Random(3),
  );

  VerseCompletedEvent verse(int surah, int ayah, {String reciter = 'imam'}) =>
      VerseCompletedEvent(
        surah: surah,
        ayah: ayah,
        reciterId: reciter,
        playbackRevision: 1,
      );

  Future<void> listen(
    AfterListeningTracker t,
    int surah,
    Iterable<int> ayahs,
  ) async {
    for (final ayah in ayahs) {
      await t.onVerse(verse(surah, ayah));
    }
  }

  setUp(() async {
    enabled = true;
    harness = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'epreuve'],
    );
    passages = QuizListeningLocalDataSource(harness.database.db);
    epreuve = EpreuveRepositoryImpl(harness.dist.store);
  });

  tearDown(() => harness.dispose());

  group('verses heard to their end', () {
    test('a queue across two surahs gives each track its verse', () {
      const spans = [
        PlaylistSpan(
          surah: 18,
          reciterId: 'imam',
          startIndex: 0,
          length: 3,
          firstAyah: 108,
        ),
        PlaylistSpan(
          surah: 19,
          reciterId: 'imam',
          startIndex: 3,
          length: 98,
          firstAyah: 1,
        ),
      ];
      expect(verseAtGlobalIndex(spans, 0)?.ayah, 108);
      expect(verseAtGlobalIndex(spans, 2)?.surah, 18);
      expect(verseAtGlobalIndex(spans, 2)?.ayah, 110);
      expect(verseAtGlobalIndex(spans, 3)?.surah, 19);
      expect(verseAtGlobalIndex(spans, 3)?.ayah, 1);
      expect(verseAtGlobalIndex(spans, 101), isNull);
    });

    test('a full surah starts with its introduction, file 000', () {
      const spans = [
        PlaylistSpan(
          surah: 112,
          reciterId: 'imam',
          startIndex: 0,
          length: 5,
          firstAyah: 1,
          filePaths: [
            '/a/112/112-000.mp3',
            '/a/112/112-001.mp3',
            '/a/112/112-002.mp3',
            '/a/112/112-003.mp3',
            '/a/112/112-004.mp3',
          ],
        ),
      ];
      expect(verseAtGlobalIndex(spans, 0)?.ayah, 0);
      expect(verseAtGlobalIndex(spans, 1)?.ayah, 1);
      expect(verseAtGlobalIndex(spans, 4)?.ayah, 4);
    });

    test('the introduction never counts in a passage', () async {
      final t = tracker();
      await listen(t, 18, [0, 1, 2, 3, 4]);
      expect(await passages.latestPending(), isNull);
      await listen(t, 18, [5]);
      expect((await passages.latestPending())!.startAyah, 1);
    });
  });

  group('passages', () {
    test('verses heard without the Wolof make no card, and end the one '
        'being built', () async {
      final t = tracker();
      await listen(t, 18, [1, 2, 3]);
      for (final ayah in [4, 5, 6, 7, 8, 9]) {
        await t.onVerse(
          VerseCompletedEvent(
            surah: 18,
            ayah: ayah,
            reciterId: 'imam',
            playbackRevision: 1,
            mode: AudioMode.arabicOnly,
          ),
        );
      }
      await listen(t, 18, [10, 11]);
      expect(await passages.latestPending(), isNull);
    });

    test('five consecutive verses make a card with an A and a B question '
        'on two verses', () async {
      final t = tracker();
      await listen(t, 18, [1, 2, 3, 4]);
      expect(await passages.latestPending(), isNull);
      await listen(t, 18, [5]);
      final passage = (await passages.latestPending())!;
      expect(passage.surah, 18);
      expect((passage.startAyah, passage.endAyah, passage.nextAyah), (1, 5, 6));
      expect(passage.reciterId, 'imam');
      expect(t.currentPending, passage);
      final catalog = await epreuve.catalog();
      final questions = [
        for (final id in passage.questionIds) catalog.byId(id)!,
      ];
      expect(questions.map((q) => q.format), ['A', 'B']);
      expect(questions[0].ayah, isNot(questions[1].ayah));
      for (final question in questions) {
        expect(question.ayah, inInclusiveRange(1, 5));
      }
    });

    test('a repeated verse is ignored, a jump starts again', () async {
      final t = tracker();
      await listen(t, 18, [1, 2, 2, 3, 1, 4]);
      expect(await passages.latestPending(), isNull);
      await listen(t, 18, [9, 10, 11, 12]);
      expect(await passages.latestPending(), isNull);
      await listen(t, 18, [13]);
      final passage = (await passages.latestPending())!;
      expect((passage.startAyah, passage.endAyah), (9, 13));
    });

    test('the end of the surah closes a shorter passage', () async {
      final t = tracker();
      await listen(t, 112, [1, 2, 3]);
      expect(await passages.latestPending(), isNull);
      await listen(t, 112, [4]);
      final passage = (await passages.latestPending())!;
      expect((passage.startAyah, passage.endAyah), (1, 4));
      expect(passage.nextAyah, isNull);
    });

    test('30 minutes at least between two cards', () async {
      final t = tracker();
      await listen(t, 18, [1, 2, 3, 4, 5]);
      final first = (await passages.latestPending())!;
      await passages.save(
        first.copyWith(status: ListeningPassageStatus.completed),
      );
      harness.now = harness.now.add(const Duration(minutes: 10));
      await listen(t, 18, [20, 21, 22, 23, 24]);
      expect(await passages.latestPending(), isNull);
      harness.now = harness.now.add(const Duration(minutes: 21));
      await listen(t, 18, [25]);
      final second = (await passages.latestPending())!;
      expect((second.startAyah, second.endAyah), (20, 25));
    });

    test('no card without two questions', () async {
      final t = tracker();
      // The end of the surah with a single verse heard: one question only.
      await listen(t, 112, [4]);
      expect(await passages.latestPending(), isNull);
      final picked = drawAfterListeningQuestions(
        catalog: await epreuve.catalog(),
        surah: 112,
        startAyah: 2,
        endAyah: 2,
        askedVerses: const {},
        count: 2,
        random: Random(1),
      );
      expect(picked, isEmpty, reason: '112:2 has no question');
    });

    test('a verse asked in the last 7 days is not asked again', () async {
      final catalog = await epreuve.catalog();
      final picked = drawAfterListeningQuestions(
        catalog: catalog,
        surah: 18,
        startAyah: 1,
        endAyah: 5,
        askedVerses: {'18:1', '18:2', '18:3'},
        count: 2,
        random: Random(1),
      );
      expect(picked.map((q) => q.ayah).toSet(), {4, 5});
    });

    test('the card grows with the tafsir until « Répondre »', () async {
      final t = tracker();
      await listen(t, 18, [1, 2, 3, 4, 5, 6, 7]);
      final passage = (await passages.latestPending())!;
      expect((passage.startAyah, passage.endAyah, passage.nextAyah), (1, 7, 8));
      final start = StartAfterListeningUseCase(
        passages: passages,
        epreuve: epreuve,
        rules: harness.rules,
        texts: QuizTextsRepositoryImpl(harness.dist.store),
        progress: harness.progress,
        clock: harness.clock,
        random: Random(2),
      );
      final (session, started) = await start(passage.id);
      expect(session.kind, QuizSessionKind.afterListening);
      expect(session.items, hasLength(2));
      expect(started.status, ListeningPassageStatus.started);
      await t.refresh();
      expect(t.currentPending, isNull);
      // Fixed from now on: the next verses start a new run.
      await listen(t, 18, [8]);
      final fixed = (await passages.passage(passage.id))!;
      expect(fixed.endAyah, 7);
      expect(fixed.questionIds, passage.questionIds);
    });

    test('nothing while the game is switched off', () async {
      enabled = false;
      final t = tracker();
      await listen(t, 18, [1, 2, 3, 4, 5, 6]);
      expect(await passages.latestPending(), isNull);
    });

    test('a surah heard before the quiz was ready makes its card when it is '
        'heard again', () async {
      final t = tracker();
      enabled = false;
      await listen(t, 1, [1, 2, 3, 4, 5, 6, 7]);
      enabled = true;
      await listen(t, 1, [1, 2]);
      final passage = (await passages.latestPending())!;
      expect((passage.startAyah, passage.endAyah), (1, 7));
      // Once the card is there, hearing it again changes nothing.
      await listen(t, 1, [3, 4, 5]);
      expect((await passages.latestPending())!.id, passage.id);
    });

    test('« Plus tard » keeps the passage after a restart', () async {
      final t = tracker();
      await listen(t, 18, [1, 2, 3, 4, 5]);
      final passage = (await passages.latestPending())!;
      await t.dispose();
      final restarted = tracker();
      final verses = StreamController<VerseCompletedEvent>();
      await restarted.start(verses.stream);
      expect(restarted.currentPending, passage);
      await verses.close();
      await restarted.dispose();
    });

    test('a new card replaces the one never opened', () async {
      final t = tracker();
      await listen(t, 18, [1, 2, 3, 4, 5]);
      final first = (await passages.latestPending())!;
      harness.now = harness.now.add(const Duration(hours: 1));
      await listen(t, 18, [30, 31, 32, 33, 34]);
      final second = (await passages.latestPending())!;
      expect(second.id, isNot(first.id));
      expect(await passages.passage(first.id), isNull);
    });

    test('answers on epreuve cards count as asked verses', () async {
      final t = tracker();
      await listen(t, 18, [1, 2, 3, 4, 5]);
      final passage = (await passages.latestPending())!;
      final start = StartAfterListeningUseCase(
        passages: passages,
        epreuve: epreuve,
        rules: harness.rules,
        texts: QuizTextsRepositoryImpl(harness.dist.store),
        progress: harness.progress,
        clock: harness.clock,
      );
      var (session, _) = await start(passage.id);
      final result = await harness.answer(session, correct: false);
      session = result.session;
      final asked = await passages.versesAskedSince(
        harness.clock.nowUtc().subtract(const Duration(days: 7)),
      );
      final first = session.items.first.link;
      expect(asked, contains('${first.surah}:${first.ayah}'));
      final card = await harness.progress.card(
        session.items.first.knowledgeKey,
      );
      expect(card, isNotNull, reason: 'a mistake goes to the revision');
    });
  });
}
