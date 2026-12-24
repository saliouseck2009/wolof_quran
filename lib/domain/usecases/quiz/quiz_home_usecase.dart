import 'package:equatable/equatable.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../entities/practice/practice_summary.dart';
import '../../entities/quiz/memorisation.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/quiz_features.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/recits_repository.dart';
import '../practice_activity_usecases.dart';
import 'challenge_usecases.dart';
import 'collection_usecases.dart';
import 'daily_question_usecases.dart';
import 'mastery_usecases.dart';
import 'memorisation_usecases.dart';
import 'quiz_game_usecases.dart';
import 'recit_overview_usecase.dart';

/// Which of the three states of the quiz home to show (Flow 1).
enum QuizHomeState {
  /// No quiz answer yet: FunHubNew.
  firstVisit,

  /// The question of the day is waiting: FunHub.
  dailyToPlay,

  /// The question of the day is played: FunHubFait.
  dailyDone,
}

/// Everything the quiz home shows, computed when it opens, on the way back
/// from a game and at midnight.
class QuizHome extends Equatable {
  final QuizHomeState state;
  final PracticeSummary practice;

  /// « N à revoir ».
  final int dueReviews;

  /// Text of today's question, for the gold card.
  final String dailyQuestionText;

  /// Outcome of today's question once played.
  final AnswerOutcome? dailyOutcome;

  final RecitsList recits;
  final QuizFeatures features;

  /// Surahs complete in the collection; null when its content is not
  /// installed.
  final int? completedSurahs;

  /// The zone worked last and its success, with the names of the surahs.
  final (MemoZone, MemoSuccess, Map<int, String>)? memorisation;

  /// The record of the challenge with lives, 0 before the first one; null
  /// when it cannot be played.
  final int? challengeRecord;

  /// Whether the duel can be played.
  final bool duel;

  /// The surahs whose verses are being learned; null when the path is
  /// closed.
  final MasteryProgress? mastery;

  const QuizHome({
    required this.state,
    required this.practice,
    required this.dueReviews,
    required this.dailyQuestionText,
    required this.dailyOutcome,
    required this.recits,
    required this.features,
    this.completedSurahs,
    this.memorisation,
    this.challengeRecord,
    this.duel = false,
    this.mastery,
  });

  @override
  List<Object?> get props => [
    state,
    practice,
    dueReviews,
    dailyQuestionText,
    dailyOutcome,
    recits,
    features,
    completedSurahs,
    memorisation?.$1,
    memorisation?.$2,
    challengeRecord,
    duel,
    mastery,
  ];
}

class LoadQuizHomeUseCase {
  final RecitsRepository _recits;
  final QuizRulesRepository _rules;
  final QuizProgressRepository _progress;
  final QuizClock _clock;
  final LoadPracticeSummaryUseCase _practice;
  final CountDueReviewsUseCase _countDue;
  final PickDailyQuestionUseCase _pickDaily;
  final LoadCollectionUseCase? _collection;
  final LoadMemorisationUseCase? _memorisation;
  final LoadChallengeUseCase? _challenge;
  final LoadMasteryUseCase? _mastery;

  LoadQuizHomeUseCase(
    this._recits,
    this._rules,
    this._progress,
    this._clock,
    this._practice, {
    LoadCollectionUseCase? collection,
    LoadMemorisationUseCase? memorisation,
    LoadChallengeUseCase? challenge,
    LoadMasteryUseCase? mastery,
  }) : _collection = collection,
       _memorisation = memorisation,
       _challenge = challenge,
       _mastery = mastery,
       _countDue = CountDueReviewsUseCase(_recits, _progress, _clock),
       _pickDaily = PickDailyQuestionUseCase(_recits, _progress);

  Future<QuizHome> call() async {
    final today = _clock.today();
    final features = QuizFeatures(await _rules.rules());
    final catalog = await _recits.catalog();
    final pick = await _pickDaily(today);
    final daily = await _progress.latestSession(
      QuizSessionKind.dailyQuestion,
      today.toIso(),
    );
    final answered = daily?.answers.isNotEmpty ?? false;
    final firstVisit =
        !answered && (await _progress.answeredKnowledgeKeys()).isEmpty;
    return QuizHome(
      state: firstVisit
          ? QuizHomeState.firstVisit
          : answered
          ? QuizHomeState.dailyDone
          : QuizHomeState.dailyToPlay,
      practice: await _practice(),
      dueReviews: await _countDue(),
      // The game started today keeps its snapshot; else the day's pick.
      dailyQuestionText:
          daily?.items.single.question ??
          catalog.question(pick.questionId)?.question ??
          '',
      dailyOutcome: answered ? daily!.answers.first.outcome : null,
      recits: await LoadRecitsListUseCase(_recits, _progress)(),
      features: features,
      completedSurahs: features.isAvailable(QuizFeature.collection)
          ? (await _collection?.call())?.completedCount
          : null,
      memorisation: features.isAvailable(QuizFeature.memorisation)
          ? await _memorisation?.lastZone()
          : null,
      challengeRecord: features.isAvailable(QuizFeature.challenge)
          ? switch (await _challenge?.call()) {
              final challenge? => challenge.records[ChallengeMode.lives] ?? 0,
              null => null,
            }
          : null,
      // Both draw from the same packs.
      duel:
          features.isAvailable(QuizFeature.duel) &&
          await _challenge?.call() != null,
      mastery: features.isAvailable(QuizFeature.mastery)
          ? await _mastery?.all()
          : null,
    );
  }
}
