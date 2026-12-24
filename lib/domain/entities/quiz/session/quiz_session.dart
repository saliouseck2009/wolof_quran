import 'package:equatable/equatable.dart';

import '../../../../core/reading/local_date.dart';
import '../mastery.dart' show MasteryStage;
import '../progress/answer_outcome.dart';
import '../progress/knowledge_key.dart';
import '../progress/progress_rules.dart';
import '../quiz_verse.dart';
import '../recits_catalog.dart';

enum QuizSessionKind {
  manche('manche'),
  revision('revision'),

  /// 3 questions drawn at random, without stars nor unlocking.
  quickRound('rapide'),

  /// The question of the day: one question, ref = its local day.
  dailyQuestion('qdj'),

  /// Guess the surah from an excerpt, by ear or by reading.
  devine('devine'),

  /// Questions on the tafsir verses just heard; ref = the passage id.
  afterListening('ecoute'),

  /// What the player knows of the surahs: number, name, meaning.
  collection('collection'),

  /// The first test on the verses of a surah, replaced by the mastery path
  /// before it was ever opened to players. A phone used for the trials may
  /// hold such games.
  surahTest('epreuve'),

  /// Verses of a zone the player knows by heart: one game at a time.
  memorisation('memorisation'),

  /// As many right answers as possible with a few lives; ref = the mode.
  challenge('defi'),

  /// The mastery path. The ref says what is learned: verses (`verset:67:1-7`,
  /// `verset:67`) or numbers of surahs (`numero:1-6`, `numero`).
  masteryPractice('maitrise_exercice', MasteryStage.practice),
  masteryConfirmation('maitrise_confirmation', MasteryStage.confirmation),
  masteryUpkeep('maitrise_entretien', MasteryStage.upkeep);

  final String storageName;

  /// What an answer does to what the player masters; null in other games.
  final MasteryStage? masteryStage;

  const QuizSessionKind(this.storageName, [this.masteryStage]);

  static QuizSessionKind ofMastery(MasteryStage stage) =>
      values.firstWhere((kind) => kind.masteryStage == stage);

  static QuizSessionKind fromStorage(String name) =>
      values.firstWhere((kind) => kind.storageName == name);
}

enum QuizSessionStatus {
  inProgress('in_progress'),
  completed('completed'),
  abandoned('abandoned');

  final String storageName;

  const QuizSessionStatus(this.storageName);

  static QuizSessionStatus fromStorage(String name) =>
      values.firstWhere((status) => status.storageName == name);
}

/// What the question engine may do in a game. The engine knows nothing
/// else about the game.
class QuizGameParams extends Equatable {
  /// « Retirer une réponse » and « Voir le verset ».
  final bool helpsAllowed;

  /// Mistakes create review cards (not in the Duel, later).
  final bool sendsToRevision;

  /// A mistake is asked again later in the same game, once.
  final bool retryAfterError;

  /// Answers move the review cards (revision).
  final bool isRevision;

  /// The game ends with this many mistakes; null: it ends with its
  /// questions.
  final int? lives;

  const QuizGameParams({
    required this.helpsAllowed,
    required this.sendsToRevision,
    required this.retryAfterError,
    required this.isRevision,
    this.lives,
  });

  static const QuizGameParams manche = QuizGameParams(
    helpsAllowed: true,
    sendsToRevision: true,
    retryAfterError: false,
    isRevision: false,
  );

  /// Same as a round: mistakes go to the revision of tomorrow.
  static const QuizGameParams quickRound = manche;

  /// Same as a round: helps allowed, a mistake goes to the revision.
  static const QuizGameParams dailyQuestion = manche;

  /// Helps allowed (the second one replays the verse in Wolof), a mistake
  /// goes to the revision.
  static const QuizGameParams afterListening = manche;

  static const QuizGameParams devine = QuizGameParams(
    helpsAllowed: false,
    sendsToRevision: true,
    retryAfterError: false,
    isRevision: false,
  );

  /// No help: the screen says what is left to find.
  static const QuizGameParams collection = devine;

  static const QuizGameParams surahTest = devine;

  static const QuizGameParams memorisation = devine;

  /// No help; a mistake comes back in the path itself, never in the
  /// general revision: a long surah would drown it.
  static const QuizGameParams mastery = QuizGameParams(
    helpsAllowed: false,
    sendsToRevision: false,
    retryAfterError: false,
    isRevision: false,
  );

  /// No help, no resume: [lives] mistakes end the game.
  const QuizGameParams.challenge(int this.lives)
    : helpsAllowed = false,
      sendsToRevision = true,
      retryAfterError = false,
      isRevision = false;

  static const QuizGameParams revision = QuizGameParams(
    helpsAllowed: true,
    sendsToRevision: true,
    retryAfterError: true,
    isRevision: true,
  );

  Map<String, Object?> toJson() => {
    'helps_allowed': helpsAllowed,
    'sends_to_revision': sendsToRevision,
    'retry_after_error': retryAfterError,
    'is_revision': isRevision,
    if (lives != null) 'lives': lives,
  };

  factory QuizGameParams.fromJson(Map<String, dynamic> json) => QuizGameParams(
    helpsAllowed: json['helps_allowed'] as bool? ?? true,
    sendsToRevision: json['sends_to_revision'] as bool? ?? true,
    retryAfterError: json['retry_after_error'] as bool? ?? false,
    isRevision: json['is_revision'] as bool? ?? false,
    lives: json['lives'] as int?,
  );

  @override
  List<Object?> get props => [
    helpsAllowed,
    sendsToRevision,
    retryAfterError,
    isRevision,
    lives,
  ];
}

/// A question as frozen in a game: its text, choices in the displayed
/// order, explanation and verses. A resume reads this snapshot, never the
/// content pack.
class QuizItem extends Equatable {
  final String questionId;
  final KnowledgeKey knowledgeKey;

  /// Game the knowledge comes from (`recits`).
  final String game;

  /// Variant 2 in a revision: « Formulée autrement ».
  final bool reformulated;

  final String question;

  /// In the displayed order.
  final List<QuizChoice> choices;

  final String explanation;
  final QuizVerseRange link;
  final QuizVerseHint? hint;

  /// Where the question comes from, for the screens after the answer
  /// (`recit_id`, `manche_id`).
  final Map<String, String> context;

  const QuizItem({
    required this.questionId,
    required this.knowledgeKey,
    required this.game,
    required this.reformulated,
    required this.question,
    required this.choices,
    required this.explanation,
    required this.link,
    required this.hint,
    this.context = const {},
  });

  int get correctIndex => choices.indexWhere((choice) => choice.correct);

  QuizChoice get correctChoice => choices[correctIndex];

  @override
  List<Object?> get props => [
    questionId,
    knowledgeKey,
    game,
    reformulated,
    question,
    choices,
    explanation,
    link,
    hint,
    context,
  ];
}

/// One turn of the play order: an item and its attempt (1, or 2 for the
/// retry after a mistake in a revision).
class QueueEntry extends Equatable {
  final int itemIndex;
  final int attempt;

  const QueueEntry(this.itemIndex, [this.attempt = 1]);

  @override
  List<Object?> get props => [itemIndex, attempt];

  @override
  String toString() => '[$itemIndex,$attempt]';
}

/// An answer as stored.
class RecordedAnswer extends Equatable {
  final int itemIndex;
  final int attempt;
  final String questionId;
  final AnswerOutcome outcome;
  final HelpUsage help;

  /// In the displayed order; [noChoice] when the time ran out.
  final int chosenIndex;
  final LocalDate localDate;

  /// Time taken, when measured.
  final int? durationMs;

  static const int noChoice = -1;

  const RecordedAnswer({
    required this.itemIndex,
    required this.attempt,
    required this.questionId,
    required this.outcome,
    required this.help,
    required this.chosenIndex,
    required this.localDate,
    this.durationMs,
  });

  @override
  List<Object?> get props => [
    itemIndex,
    attempt,
    questionId,
    outcome,
    help,
    chosenIndex,
    localDate,
    durationMs,
  ];
}

/// Result of a finished game.
class QuizSessionResult extends Equatable {
  /// Stars of a round; null for a revision.
  final int? stars;

  final int alone;
  final int withHelp;
  final int wrong;

  const QuizSessionResult({
    required this.stars,
    required this.alone,
    required this.withHelp,
    required this.wrong,
  });

  Map<String, Object?> toJson() => {
    'stars': stars,
    'alone': alone,
    'with_help': withHelp,
    'wrong': wrong,
  };

  factory QuizSessionResult.fromJson(Map<String, dynamic> json) =>
      QuizSessionResult(
        stars: json['stars'] as int?,
        alone: json['alone'] as int? ?? 0,
        withHelp: json['with_help'] as int? ?? 0,
        wrong: json['wrong'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [stars, alone, withHelp, wrong];
}

/// A saved game: everything needed to resume it exactly where it was.
class QuizSession extends Equatable {
  final String id;
  final QuizSessionKind kind;

  /// Round id (`m-musa-2`), or `revision`.
  final String ref;

  final String contentVersion;
  final ProgressRules rules;
  final QuizGameParams params;
  final List<QuizItem> items;
  final List<QueueEntry> queue;

  /// Index in [queue] of the next turn to play.
  final int position;

  final int streak;

  /// Helps already used on the current turn.
  final HelpUsage pendingHelp;

  final QuizSessionStatus status;
  final QuizSessionResult? result;

  /// Answers given so far, in order.
  final List<RecordedAnswer> answers;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// What the game froze at its start besides its rules.
  final Map<String, Object?> context;

  const QuizSession({
    required this.id,
    required this.kind,
    required this.ref,
    required this.contentVersion,
    required this.rules,
    required this.params,
    required this.items,
    required this.queue,
    required this.position,
    required this.streak,
    required this.pendingHelp,
    required this.status,
    required this.result,
    required this.answers,
    required this.createdAt,
    required this.updatedAt,
    this.context = const {},
  });

  bool get isCompleted => status == QuizSessionStatus.completed;

  /// The turn to play, or null once every turn is answered.
  QueueEntry? get current => position < queue.length ? queue[position] : null;

  /// Items still played, in item order. An item whose question was
  /// withdrawn during the game leaves the queue, and with it the progress
  /// bar and the result.
  List<int> get activeItemIndices {
    final active = {for (final entry in queue) entry.itemIndex};
    return [
      for (var i = 0; i < items.length; i++)
        if (active.contains(i)) i,
    ];
  }

  /// Outcome of the first attempt of each item, null when not answered.
  List<AnswerOutcome?> get firstOutcomes {
    final outcomes = List<AnswerOutcome?>.filled(items.length, null);
    for (final answer in answers) {
      if (answer.attempt == 1) outcomes[answer.itemIndex] = answer.outcome;
    }
    return outcomes;
  }

  /// Outcome of each turn of the queue, retries included, null when not
  /// answered.
  List<AnswerOutcome?> get turnOutcomes {
    final outcomes = {
      for (final answer in answers)
        QueueEntry(answer.itemIndex, answer.attempt): answer.outcome,
    };
    return [for (final entry in queue) outcomes[entry]];
  }

  /// Right answers given so far (« 1 bonne réponse gardée »).
  int get correctAnswers =>
      answers.where((answer) => answer.outcome.isCorrect).length;

  @override
  List<Object?> get props => [
    id,
    kind,
    ref,
    contentVersion,
    rules,
    params,
    items,
    queue,
    position,
    streak,
    pendingHelp,
    status,
    result,
    answers,
    createdAt,
    updatedAt,
    context,
  ];
}
