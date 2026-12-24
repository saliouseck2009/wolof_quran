import 'package:equatable/equatable.dart';

import '../../../core/reading/local_date.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/progress/knowledge_key.dart';
import '../../entities/quiz/progress/review_card.dart';
import '../../entities/quiz/session/quiz_session.dart';

/// An answer to record.
class RecordAnswerCommand extends Equatable {
  final String sessionId;
  final QueueEntry entry;

  /// Index of the touched choice, in the displayed order; null when the
  /// time ran out, which counts as a mistake.
  final int? chosenIndex;

  final int? durationMs;

  /// When the answer was given (stored in UTC).
  final DateTime answeredAt;

  /// The local day the answer counts for.
  final LocalDate localDate;

  /// Asked at the end of the game after a right answer, or a wrong one.
  /// Added with the answer: closing the app never loses it.
  final QuizItem? ifRight;
  final QuizItem? ifWrong;

  const RecordAnswerCommand({
    required this.sessionId,
    required this.entry,
    required this.chosenIndex,
    required this.answeredAt,
    required this.localDate,
    this.durationMs,
    this.ifRight,
    this.ifWrong,
  });

  @override
  List<Object?> get props => [
    sessionId,
    entry,
    chosenIndex,
    durationMs,
    answeredAt,
    localDate,
    ifRight,
    ifWrong,
  ];
}

class RecordAnswerResult extends Equatable {
  final AnswerOutcome outcome;

  /// True when this attempt was already stored (double tap, retried call):
  /// nothing changed.
  final bool alreadyRecorded;

  /// The game after the answer.
  final QuizSession session;

  /// The review card of the knowledge after the answer, if any.
  final ReviewCard? card;

  const RecordAnswerResult({
    required this.outcome,
    required this.alreadyRecorded,
    required this.session,
    required this.card,
  });

  @override
  List<Object?> get props => [outcome, alreadyRecorded, session, card];
}

/// Best and last marks of a finished round.
class MancheResult extends Equatable {
  final String mancheId;
  final String recitId;
  final int bestStars;
  final int lastStars;
  final int completedCount;

  /// When the round was finished the first time, in UTC.
  final DateTime? firstCompletedAt;

  const MancheResult({
    required this.mancheId,
    required this.recitId,
    required this.bestStars,
    required this.lastStars,
    required this.completedCount,
    this.firstCompletedAt,
  });

  @override
  List<Object?> get props => [
    mancheId,
    recitId,
    bestStars,
    lastStars,
    completedCount,
    firstCompletedAt,
  ];
}

/// The question chosen for a local day.
class DailyPick extends Equatable {
  final LocalDate date;
  final String questionId;
  final KnowledgeKey knowledgeKey;

  const DailyPick({
    required this.date,
    required this.questionId,
    required this.knowledgeKey,
  });

  @override
  List<Object?> get props => [date, questionId, knowledgeKey];
}

/// The player's quiz progress. [recordAnswer] is the only place that
/// writes the progress of an answer.
abstract class QuizProgressRepository {
  Future<QuizSession?> inProgress(QuizSessionKind kind, String ref);

  /// Every game of [kind] in progress.
  Future<List<QuizSession>> inProgressSessions(QuizSessionKind kind);

  /// Saves a new game. When another game of the same round is already in
  /// progress, that game is returned instead.
  Future<QuizSession> createSession(QuizSession session);

  Future<QuizSession?> session(String id);

  /// Saves the helps used on the current turn as soon as they are used.
  Future<void> saveHelp(String sessionId, HelpUsage help);

  /// In one transaction: the answer, the review card or what the player
  /// masters, the activity of the day, the position and streak of the game,
  /// and when it is the last turn the end of the game with its result. An
  /// attempt is counted once.
  Future<RecordAnswerResult> recordAnswer(RecordAnswerCommand command);

  /// Takes withdrawn items out of a game in progress; ends it when nothing
  /// is left to play. Returns the updated game.
  Future<QuizSession?> removeItems(String sessionId, Set<int> itemIndices);

  /// Deletes review cards that have no question left to show.
  Future<void> deleteCards(Iterable<KnowledgeKey> keys);

  /// The game of [kind] and [ref] started last, whatever its status.
  Future<QuizSession?> latestSession(QuizSessionKind kind, String ref);

  /// The question chosen for [date], or null.
  Future<DailyPick?> dailyPick(LocalDate date);

  /// Saves [pick] unless [DailyPick.date] already has one; returns the
  /// pick kept for that date.
  Future<DailyPick> saveDailyPick(DailyPick pick);

  Future<void> deleteDailyPick(LocalDate date);

  /// Picks from [from] on.
  Future<List<DailyPick>> dailyPicksFrom(LocalDate from);

  /// Ids of the questions answered as a question of the day.
  Future<Set<String>> dailyQuestionIdsAnswered();

  /// Last answer instant (ms UTC) by knowledge key.
  Future<Map<String, int>> lastAnswerByKnowledge();

  /// Knowledge keys with at least one recorded answer, in any game.
  Future<Set<String>> answeredKnowledgeKeys();

  /// Knowledge keys starting with [prefix] found at least once, with or
  /// without help, in a game or a revision.
  Future<Set<String>> correctKnowledgeKeys(String prefix);

  /// Whether the last answer to each question starting with [prefix] was
  /// right, by knowledge key, the oldest first. The second try of a
  /// revision does not count: the answer has just been shown.
  Future<Map<String, bool>> lastAnswers(String prefix);

  /// Gives up a game in progress: it is never resumed.
  Future<void> abandon(String sessionId);

  /// Ref of the game of [kind] played last (in progress or finished), or
  /// null when none.
  Future<String?> lastPlayedRef(QuizSessionKind kind);

  /// Results of the finished rounds, by round id.
  Future<Map<String, MancheResult>> mancheResults();

  /// Cards due on [today], the oldest first.
  Future<List<ReviewCard>> dueCards(LocalDate today, {int? limit});

  Future<ReviewCard?> card(KnowledgeKey key);

  /// Earliest due date of the active cards, or null when there is none.
  Future<LocalDate?> nextDueDate();

  /// Quiz answers counted on [date].
  Future<int> answersOn(LocalDate date);

  /// Erases the quiz progress; the days of practice stay.
  Future<void> clear();

  /// Adds [items] at the end of the game in progress [sessionId].
  Future<QuizSession?> appendItems(String sessionId, List<QuizItem> items);

  /// Ends the game in progress [sessionId] with what was played, or
  /// abandons it when nothing was.
  Future<QuizSession?> finishEarly(String sessionId);

  /// The most right answers in a finished game [ref]; 0 when none.
  Future<int> bestScore(QuizSessionKind kind, String ref);
}
