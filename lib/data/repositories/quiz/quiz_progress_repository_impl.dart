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
