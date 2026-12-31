import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_installer.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_source.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_rules_repository.dart';
import 'package:wolof_quran/domain/usecases/quiz/daily_question_usecases.dart';

import '../../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness h;

  setUp(() async => h = await QuizGameHarness.create());
  tearDown(() => h.dispose());

  test('the same question all day, a new one tomorrow', () async {
    final today = h.clock.today();
    final first = await h.pickDaily(today);
    expect(first.questionId, 'adam-AD01-v1');
    expect((await h.pickDaily(today)).questionId, first.questionId);

    final tomorrow = await h.pickDaily(today.addDays(1));
    expect(tomorrow.questionId, isNot(first.questionId));
    expect(tomorrow.questionId, endsWith('-v1'));
  });

  test('two requests at once keep one pick', () async {
    final today = h.clock.today();
    final picks = await Future.wait([h.pickDaily(today), h.pickDaily(today)]);
    expect(picks[0], picks[1]);
  });

  test('a finished story is skipped, answered facts too', () async {
    var adam = await h.startManche('m-adam-1');
    while (adam.current != null) {
      adam = (await h.answer(adam, correct: true)).session;
    }

    final pick = await h.pickDaily(h.clock.today());

    expect(pick.questionId, startsWith('nuh-'));
  });

  test('answering validates the day; it is played once', () async {
    var game = await h.startDaily();
    expect(game.kind, QuizSessionKind.dailyQuestion);
    expect(game.ref, '2026-12-14');
    expect(game.items.single.questionId, 'adam-AD01-v1');

    game = (await h.answer(game, correct: false)).session;

    expect(game.isCompleted, isTrue);
    expect(await h.progress.answersOn(h.clock.today()), 1);
    final card = await h.progress.card(game.items.single.knowledgeKey);
    expect(card?.dueDate.toIso(), '2026-12-15');
    // Opening it again the same day reads the played game.
    final again = await h.startDaily();
    expect(again.id, game.id);
    expect(again.isCompleted, isTrue);
    expect(await h.progress.dailyQuestionIdsAnswered(), {'adam-AD01-v1'});

    h.nextDay();
    final tomorrow = await h.startDaily();
    expect(tomorrow.id, isNot(game.id));
    expect(tomorrow.isCompleted, isFalse);
  });

  test('leaving before answering records nothing, same game later', () async {
    final game = await h.startDaily();

    final again = await h.startDaily();

    expect(again.id, game.id);
    expect(again.items.single.choices, game.items.single.choices);
    expect(await h.progress.answersOn(h.clock.today()), 0);
  });

  test('a withdrawn pick not played yet is chosen again', () async {
    final today = h.clock.today();
    final before = await h.pickDaily(today);
    await _withdraw(h, {before.questionId});

    final after = await h.pickDaily(today);

    expect(after.questionId, isNot(before.questionId));
    expect(after.knowledgeKey, isNot(KnowledgeKey.recit('adam-AD01')));
  });

  test('a game left open gives way when its question is withdrawn', () async {
    final before = await h.startDaily();
    final withdrawn = before.items.single.questionId;
    await _withdraw(h, {withdrawn});

    final after = await h.startDaily();

    expect(after.items.single.questionId, isNot(withdrawn));
    expect(
      after.items.single.questionId,
      (await h.pickDaily(h.clock.today())).questionId,
    );
    expect((await h.startDaily()).id, after.id);
    final status = LoadDailyQuestionStatusUseCase(
      _Rules(active: true),
      h.progress,
      h.clock,
    );
    expect(await status(), DailyQuestionStatus.waiting);
    await h.answer(after, correct: true);
    expect(await status(), DailyQuestionStatus.done);
  });

  test('a question already answered stays, even withdrawn', () async {
    final game = await h.startDaily();
    await h.answer(game, correct: true);
    await _withdraw(h, {game.items.single.questionId});

    final again = await h.startDaily();

    expect(again.id, game.id);
    expect(again.answers, hasLength(1));
  });

  test('the app home follows the question of the day', () async {
    final rules = _Rules(active: true);
    final status = LoadDailyQuestionStatusUseCase(rules, h.progress, h.clock);
    expect(await status(), DailyQuestionStatus.waiting);
    // Asking does not pick the question.
    expect(await h.progress.dailyPick(h.clock.today()), isNull);

    final game = await h.startDaily();
    expect(await status(), DailyQuestionStatus.waiting);
    await h.answer(game, correct: false);
    expect(await status(), DailyQuestionStatus.done);

    h.nextDay();
    expect(await status(), DailyQuestionStatus.waiting);

    rules.active = false;
    expect(await status(), DailyQuestionStatus.unavailable);
  });

  test('the picks are erased with the quiz progress', () async {
    await h.pickDaily(h.clock.today());
    await h.progress.clear();
    expect(await h.progress.dailyPick(h.clock.today()), isNull);
  });
}

class _Rules implements QuizRulesRepository {
  bool active;

  _Rules({required this.active});

  @override
  Future<QuizRules> rules() async => QuizRules(
    reviewStepsDays: const [1],
    errorReturnStep: 1,
    hintKeepsStep: true,
    stars: const {},
    games: {'question_du_jour': QuizGameRule(active: active, wave: 1)},
    activeWaves: const {1},
  );
}

Future<void> _withdraw(QuizGameHarness h, Set<String> ids) async {
  final manifest =
      jsonDecode(File('docs/quiz/dist/manifest.json').readAsStringSync())
          as Map<String, dynamic>;
  final current = (await h.dist.store.readCurrent())!;
  manifest['version_contenu'] = '${manifest['version_contenu']}-w';
  manifest['retraits'] = [...current.withdrawals, ...ids];
  await QuizContentInstaller(
    source: _Published(manifest),
    store: h.dist.store,
    packIds: current.packIds,
  ).install();
}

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
