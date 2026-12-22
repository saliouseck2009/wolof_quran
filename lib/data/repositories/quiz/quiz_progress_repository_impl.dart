import '../../../core/quiz/quiz_clock.dart';
import '../../../core/reading/local_date.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import '../../../domain/entities/quiz/progress/knowledge_key.dart';
import '../../../domain/entities/quiz/progress/review_card.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/repositories/quiz/quiz_progress_repository.dart';
import '../../datasources/quiz/quiz_progress_local_data_source.dart';

class QuizProgressRepositoryImpl implements QuizProgressRepository {
  final QuizProgressLocalDataSource _local;
  final QuizClock _clock;

  QuizProgressRepositoryImpl(this._local, this._clock);

  @override
  Future<QuizSession?> inProgress(QuizSessionKind kind, String ref) =>
      _local.inProgress(kind, ref);

  @override
  Future<List<QuizSession>> inProgressSessions(QuizSessionKind kind) =>
      _local.inProgressSessions(kind);

  @override
  Future<QuizSession> createSession(QuizSession session) =>
      _local.createSession(session);

  @override
  Future<QuizSession?> session(String id) => _local.session(id);

  @override
  Future<void> saveHelp(String sessionId, HelpUsage help) =>
      _local.saveHelp(sessionId, help, _clock.nowUtc().millisecondsSinceEpoch);

  @override
  Future<RecordAnswerResult> recordAnswer(RecordAnswerCommand command) =>
      _local.recordAnswer(command);

  @override
  Future<QuizSession?> removeItems(String sessionId, Set<int> itemIndices) =>
      _local.removeItems(
        sessionId,
        itemIndices,
        _clock.nowUtc().millisecondsSinceEpoch,
      );

  @override
  Future<QuizSession?> appendItems(String sessionId, List<QuizItem> items) =>
      _local.appendItems(
        sessionId,
        items,
        _clock.nowUtc().millisecondsSinceEpoch,
      );

  @override
  Future<QuizSession?> finishEarly(String sessionId) =>
      _local.finishEarly(sessionId, _clock.nowUtc().millisecondsSinceEpoch);

  @override
  Future<int> bestScore(QuizSessionKind kind, String ref) =>
      _local.bestScore(kind, ref);

  @override
  Future<void> deleteCards(Iterable<KnowledgeKey> keys) =>
      _local.deleteCards(keys);

  @override
  Future<QuizSession?> latestSession(QuizSessionKind kind, String ref) =>
      _local.latestSession(kind, ref);

  @override
  Future<DailyPick?> dailyPick(LocalDate date) => _local.dailyPick(date);

  @override
  Future<DailyPick> saveDailyPick(DailyPick pick) =>
      _local.saveDailyPick(pick, _clock.nowUtc().millisecondsSinceEpoch);

  @override
  Future<void> deleteDailyPick(LocalDate date) => _local.deleteDailyPick(date);

  @override
  Future<List<DailyPick>> dailyPicksFrom(LocalDate from) =>
      _local.dailyPicksFrom(from);

  @override
  Future<Set<String>> dailyQuestionIdsAnswered() =>
      _local.dailyQuestionIdsAnswered();

  @override
  Future<Map<String, int>> lastAnswerByKnowledge() =>
      _local.lastAnswerByKnowledge();

  @override
  Future<Set<String>> answeredKnowledgeKeys() => _local.answeredKnowledgeKeys();

  @override
  Future<Set<String>> correctKnowledgeKeys(String prefix) =>
      _local.correctKnowledgeKeys(prefix);

  @override
  Future<Map<String, bool>> lastAnswers(String prefix) =>
      _local.lastAnswers(prefix);

  @override
  Future<void> abandon(String sessionId) =>
      _local.abandon(sessionId, _clock.nowUtc().millisecondsSinceEpoch);

  @override
  Future<String?> lastPlayedRef(QuizSessionKind kind) =>
      _local.lastPlayedRef(kind);

  @override
  Future<Map<String, MancheResult>> mancheResults() => _local.mancheResults();

  @override
  Future<List<ReviewCard>> dueCards(LocalDate today, {int? limit}) =>
      _local.dueCards(today, limit: limit);

  @override
  Future<ReviewCard?> card(KnowledgeKey key) => _local.card(key);

  @override
  Future<LocalDate?> nextDueDate() => _local.nextDueDate();

  @override
  Future<int> answersOn(LocalDate date) => _local.answersOn(date);

  @override
  Future<void> clear() => _local.clear();
}
