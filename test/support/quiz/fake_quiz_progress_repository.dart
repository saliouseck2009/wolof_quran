import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/models/quiz/quiz_texts_model.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/answer_outcome.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/progress_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/review_card.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/round_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_verse.dart';
import 'package:wolof_quran/domain/entities/quiz/recits_catalog.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_progress_repository.dart';

/// The interface texts of the content source file.
QuizTexts sourceTexts() => QuizTextsModel.fromJson(
  jsonDecode(File('docs/quiz/textes/textes-quiz.json').readAsStringSync())
      as Map<String, dynamic>,
);

QuizItem fakeItem(int n, {bool hint = true, bool reformulated = false}) =>
    QuizItem(
      questionId: 'musa-MS0$n-v1',
      knowledgeKey: KnowledgeKey.recit('musa-MS0$n'),
      game: 'recits',
      reformulated: reformulated,
      question: 'Question $n ?',
      choices: [
        QuizChoice(text: 'Faux $n a', correct: false),
        QuizChoice(text: 'Juste $n', correct: true),
        QuizChoice(text: 'Faux $n b', correct: false),
      ],
      explanation: 'Explication $n',
      link: const QuizVerseRange(surah: 28, ayah: 8, ayahEnd: 8),
      hint: hint ? const QuizVerseHint(surah: 28, ayah: 9, reason: '') : null,
      context: const {'recit_id': 'musa', 'manche_id': 'm-musa-1'},
    );

QuizSession fakeSession(
  List<QuizItem> items, {
  QuizGameParams params = QuizGameParams.manche,
  QuizSessionKind kind = QuizSessionKind.manche,
  HelpUsage pendingHelp = HelpUsage.none,
}) => QuizSession(
  id: 's1',
  kind: kind,
  ref: 'm-musa-1',
  contentVersion: 'v',
  rules: ProgressRules.defaults,
  params: params,
  items: items,
  queue: [for (var i = 0; i < items.length; i++) QueueEntry(i)],
  position: 0,
  streak: 0,
  pendingHelp: pendingHelp,
  status: QuizSessionStatus.inProgress,
  result: null,
  answers: const [],
  createdAt: DateTime.utc(2026, 12, 14),
  updatedAt: DateTime.utc(2026, 12, 14),
);

/// Plays a session in memory. [gate], when set, holds each recording until
/// it completes, to test a double tap.
class FakeQuizProgressRepository implements QuizProgressRepository {
  QuizSession current;
  final List<RecordAnswerCommand> recorded = [];
  final List<HelpUsage> savedHelps = [];
  Completer<void>? gate;

  FakeQuizProgressRepository(this.current);

  @override
  Future<RecordAnswerResult> recordAnswer(RecordAnswerCommand command) async {
    recorded.add(command);
    await gate?.future;
    final s = current;
    final item = s.items[command.entry.itemIndex];
    final outcome = AnswerOutcome.of(
      correct:
          command.chosenIndex != null &&
          item.choices[command.chosenIndex!].correct,
      help: s.pendingHelp,
    );
    final position = s.position + 1;
    current = QuizSession(
      id: s.id,
      kind: s.kind,
      ref: s.ref,
      contentVersion: s.contentVersion,
      rules: s.rules,
      params: s.params,
      items: s.items,
      queue: s.queue,
      position: position,
      streak: RoundRules.nextStreak(s.streak, outcome),
      pendingHelp: HelpUsage.none,
      status: position >= s.queue.length
          ? QuizSessionStatus.completed
          : QuizSessionStatus.inProgress,
      result: null,
      answers: [
        ...s.answers,
        RecordedAnswer(
          itemIndex: command.entry.itemIndex,
          attempt: command.entry.attempt,
          questionId: item.questionId,
          outcome: outcome,
          help: s.pendingHelp,
          chosenIndex: command.chosenIndex ?? RecordedAnswer.noChoice,
          localDate: command.localDate,
        ),
      ],
      createdAt: s.createdAt,
      updatedAt: command.answeredAt,
    );
    return RecordAnswerResult(
      outcome: outcome,
      alreadyRecorded: false,
      session: current,
      card: null,
    );
  }

  @override
  Future<void> saveHelp(String sessionId, HelpUsage help) async {
    savedHelps.add(help);
    final s = current;
    current = QuizSession(
      id: s.id,
      kind: s.kind,
      ref: s.ref,
      contentVersion: s.contentVersion,
      rules: s.rules,
      params: s.params,
      items: s.items,
      queue: s.queue,
      position: s.position,
      streak: s.streak,
      pendingHelp: help,
      status: s.status,
      result: s.result,
      answers: s.answers,
      createdAt: s.createdAt,
      updatedAt: s.updatedAt,
    );
  }

  @override
  Future<QuizSession?> session(String id) async => current;

  @override
  Future<QuizSession?> inProgress(QuizSessionKind kind, String ref) async =>
      current.isCompleted ? null : current;

  @override
  Future<List<QuizSession>> inProgressSessions(QuizSessionKind kind) async =>
      current.isCompleted || current.kind != kind ? const [] : [current];

  @override
  Future<QuizSession> createSession(QuizSession session) async =>
      current = session;

  @override
  Future<QuizSession?> removeItems(
    String sessionId,
    Set<int> itemIndices,
  ) async => current;

  @override
  Future<void> deleteCards(Iterable<KnowledgeKey> keys) async {}

  @override
  Future<QuizSession?> latestSession(QuizSessionKind kind, String ref) async =>
      current.kind == kind && current.ref == ref ? current : null;

  @override
  Future<DailyPick?> dailyPick(LocalDate date) async => null;

  @override
  Future<DailyPick> saveDailyPick(DailyPick pick) async => pick;

  @override
  Future<void> deleteDailyPick(LocalDate date) async {}

  @override
  Future<List<DailyPick>> dailyPicksFrom(LocalDate from) async => const [];

  @override
  Future<Set<String>> dailyQuestionIdsAnswered() async => const {};

  @override
  Future<Map<String, int>> lastAnswerByKnowledge() async => const {};

  @override
  Future<Set<String>> answeredKnowledgeKeys() async => const {};

  @override
  Future<String?> lastPlayedRef(QuizSessionKind kind) async => null;

  @override
  Future<Map<String, MancheResult>> mancheResults() async => const {};

  @override
  Future<List<ReviewCard>> dueCards(LocalDate today, {int? limit}) async =>
      const [];

  @override
  Future<ReviewCard?> card(KnowledgeKey key) async => null;

  @override
  Future<LocalDate?> nextDueDate() async => null;

  @override
  Future<int> answersOn(LocalDate date) async => 0;

  @override
  Future<void> clear() async {}

  @override
  Future<Set<String>> correctKnowledgeKeys(String prefix) async => {};

  @override
  Future<Map<String, bool>> lastAnswers(String prefix) async => {};

  @override
  Future<QuizSession?> appendItems(
    String sessionId,
    List<QuizItem> items,
  ) async => current;

  @override
  Future<QuizSession?> finishEarly(String sessionId) async => current;

  @override
  Future<int> bestScore(QuizSessionKind kind, String ref) async => 0;

  @override
  Future<void> abandon(String sessionId) async {}
}
