import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_installer.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_source.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';

import '../../../support/quiz/quiz_game_harness.dart';

/// Withdrawals published while a game is in progress (V2): the server adds
/// question ids to the manifest, the app installs the new version.
void main() {
  late QuizGameHarness h;

  setUp(() async => h = await QuizGameHarness.create());
  tearDown(() => h.dispose());

  var published = 0;

  /// Publishes a manifest with [ids] withdrawn too, under a new content
  /// version, and installs it as the app does.
  Future<void> withdraw(Set<String> ids) async {
    final manifest =
        jsonDecode(File('docs/quiz/dist/manifest.json').readAsStringSync())
            as Map<String, dynamic>;
    final current = (await h.dist.store.readCurrent())!;
    manifest['version_contenu'] =
        '${manifest['version_contenu']}-w${++published}';
    manifest['retraits'] = [...current.withdrawals, ...ids];
    final (installed, isNew) = await QuizContentInstaller(
      source: _Published(manifest),
      store: h.dist.store,
      packIds: current.packIds,
    ).install();
    expect(isNew, isTrue);
    expect(installed.withdrawals, containsAll(ids));
  }

  Future<QuizSession> playTo(QuizSession session, List<bool> answers) async {
    var s = session;
    for (final correct in answers) {
      s = (await h.answer(s, correct: correct)).session;
    }
    return s;
  }

  group('a game in progress', () {
    test('skips a withdrawn question not played yet', () async {
      var game = await h.startManche('m-musa-1');
      expect(game.items[1].questionId, 'musa-MS02-v1');
      game = await playTo(game, [true]);

      await withdraw({'musa-MS02-v1'});
      game = await h.startManche('m-musa-1');

      expect(game.activeItemIndices, [0, 2, 3]);
      expect(game.current, const QueueEntry(2));
      game = await playTo(game, [true, true]);
      expect(game.isCompleted, isTrue);
      expect(game.result?.stars, 3);
      expect(game.result?.alone, 3);
      expect((await h.progress.mancheResults())['m-musa-1']?.bestStars, 3);
    });

    test('a withdrawn question already missed is not a mistake', () async {
      var game = await h.startManche('m-musa-1');
      game = await playTo(game, [true, false]);

      await withdraw({'musa-MS02-v1'});
      game = await h.startManche('m-musa-1');
      expect(game.current, const QueueEntry(2));
      game = await playTo(game, [true, true]);

      expect(game.result?.stars, 3);
      expect(game.result?.wrong, 0);
    });

    test('withdrawing what is left ends the game with its result', () async {
      var game = await h.startManche('m-musa-1');
      game = await playTo(game, [true, true, false]);

      await withdraw({'musa-MS04-v1'});
      game = await h.startManche('m-musa-1');

      expect(game.isCompleted, isTrue);
      expect(game.current, isNull);
      expect(game.result?.stars, 1);
      expect((await h.progress.mancheResults())['m-musa-1']?.bestStars, 1);
    });

    test('a game with nothing valid left ends without stars', () async {
      final game = await h.startManche('m-musa-1');
      await withdraw({for (final item in game.items) item.questionId});

      final ended = await h.progress.removeItems(game.id, {0, 1, 2, 3});

      expect(ended?.isCompleted, isTrue);
      expect(ended?.result?.stars, isNull);
      expect(await h.progress.mancheResults(), isEmpty);
    });

    test('stars already won are never taken back', () async {
      final game = await h.startManche('m-musa-1');
      await playTo(game, [true, true, true, true]);

      await withdraw({'musa-MS01-v1', 'musa-MS02-v1'});

      expect((await h.progress.mancheResults())['m-musa-1']?.bestStars, 3);
    });
  });

  group('revision', () {
    test('a card with every wording withdrawn is deleted', () async {
      // musa-MS13-v2 is already withdrawn in the content.
      var game = await h.startManche('m-musa-3');
      expect(game.items.last.questionId, 'musa-MS13-v1');
      game = await playTo(game, [true, true, true, false]);
      expect(await h.progress.card(KnowledgeKey.recit('musa-MS13')), isNotNull);

      h.nextDay();
      await withdraw({'musa-MS13-v1'});

      expect(await h.startRevision(), isNull);
      expect(await h.progress.card(KnowledgeKey.recit('musa-MS13')), isNull);
    });

    test(
      'the other wording is shown when the reformulation is withdrawn',
      () async {
        var game = await h.startManche('m-musa-1');
        game = await playTo(game, [false, true, true, true]);

        h.nextDay();
        await withdraw({'musa-MS01-v2'});
        final revision = (await h.startRevision())!;

        expect(revision.items.single.questionId, 'musa-MS01-v1');
        expect(revision.items.single.reformulated, isFalse);
      },
    );

    test('a question withdrawn during a revision leaves it', () async {
      var game = await h.startManche('m-musa-1');
      game = await playTo(game, [false, false, true, true]);

      h.nextDay();
      var revision = (await h.startRevision())!;
      expect(revision.items.map((i) => i.questionId), [
        'musa-MS01-v2',
        'musa-MS02-v2',
      ]);
      await withdraw({'musa-MS02-v2'});

      revision = (await h.startRevision())!;
      expect(revision.activeItemIndices, [0]);
      revision = await playTo(revision, [true]);
      expect(revision.isCompleted, isTrue);
    });
  });
}

/// The content of `docs/quiz/dist/` served with another manifest.
class _Published extends QuizContentSource {
  final Map<String, dynamic> manifest;
  final _files = FileQuizContentSource(Directory('docs/quiz/dist'));

  _Published(this.manifest);

  @override
  Future<List<int>> read(String relativePath) async =>
      relativePath == 'manifest.json'
      ? utf8.encode(jsonEncode(manifest))
      : _files.read(relativePath);
}
