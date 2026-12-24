import 'dart:io';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:wolof_quran/core/quiz/quiz_clock.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_installer.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_source.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_content_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_features.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_reminder_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/reset_quiz_usecase.dart';
import 'package:wolof_quran/data/datasources/daily_activity_local_data_source.dart';
import 'package:wolof_quran/data/repositories/practice_activity_repository_impl.dart';
import 'package:wolof_quran/domain/usecases/practice_activity_usecases.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_progress_local_data_source.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_progress_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_rules_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_texts_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/recits_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_progress_repository.dart';
import 'package:wolof_quran/data/repositories/quiz/surah_facts_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/epreuve_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/surah_test_repository_impl.dart';
import 'package:wolof_quran/domain/usecases/quiz/surah_test_usecases.dart';
import 'package:wolof_quran/data/repositories/quiz/mastery_repository_impl.dart';
import 'package:wolof_quran/domain/usecases/quiz/mastery_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/memorisation_usecases.dart';
import 'package:wolof_quran/data/repositories/quiz/memorisation_repository_impl.dart';
import 'package:wolof_quran/core/services/reminder_audio.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_audio_storage_repository.dart';
import 'package:wolof_quran/domain/usecases/quiz/challenge_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/collection_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/daily_question_usecases.dart';
import 'package:wolof_quran/data/repositories/quiz/devine_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/duel_repository_impl.dart';
import 'package:wolof_quran/domain/usecases/quiz/duel_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/medal_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_game_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_home_usecase.dart';
import 'package:wolof_quran/domain/usecases/quiz/recit_overview_usecase.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_services.dart';
import 'package:wolof_quran/data/repositories/quiz/badge_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/performance_repository_impl.dart';
import 'package:wolof_quran/domain/usecases/quiz/badge_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/performance_usecases.dart';

import '../fake_reading_goal_repository.dart';
import 'fake_quiz_settings.dart';
import 'installed_dist.dart';
import 'test_database.dart';

/// The real content, a real sqlite and a clock the test moves.
class QuizGameHarness {
  final InstalledDist dist;
  final TestDatabase database;
  DateTime now;

  late final QuizClock clock = QuizClock(clock: Clock(() => now));
  late final RecitsRepositoryImpl recits = RecitsRepositoryImpl(dist.store);
  late final QuizRulesRepositoryImpl rules = QuizRulesRepositoryImpl(
    dist.store,
  );
  late final QuizProgressRepository progress = QuizProgressRepositoryImpl(
    QuizProgressLocalDataSource(() async => database.db),
    clock,
  );
  late final StartMancheUseCase startManche = StartMancheUseCase(
    recits,
    rules,
    progress,
    clock,
    random: Random(7),
  );
  late final StartRevisionUseCase startRevision = StartRevisionUseCase(
    recits,
    rules,
    progress,
    clock,
    surahFacts: surahFacts,
    memorisation: memorisationRepository,
    epreuve: epreuve,
    texts: QuizTextsRepositoryImpl(dist.store),
    random: Random(11),
  );
  late final SurahFactsRepositoryImpl surahFacts = SurahFactsRepositoryImpl(
    dist.store,
  );
  late final LoadCollectionUseCase collection = LoadCollectionUseCase(
    surahFacts,
    progress,
    surahTestRepository,
  );
  late final SurahTestRepositoryImpl surahTestRepository =
      SurahTestRepositoryImpl(() async => database.db);
  late final EpreuveRepositoryImpl epreuve = EpreuveRepositoryImpl(dist.store);

  /// Seed of the surah test drawn next.
  int testSeed = 23;

  SurahTestServices get surahTests => SurahTestServices(
    repository: surahTestRepository,
    epreuve: epreuve,
    load: LoadSurahTestUseCase(
      epreuve,
      surahFacts,
      surahTestRepository,
      progress,
      rules,
    ),
    start: StartSurahTestUseCase(
      epreuve,
      surahTestRepository,
      QuizTextsRepositoryImpl(dist.store),
      progress,
      rules,
      clock,
      random: Random(testSeed),
    ),
    mistakes: LoadSurahTestMistakesUseCase(progress),
    audio: () => null,
  );

  /// Seed of the games of the mastery path.
  int masterySeed = 41;
  late final MasteryRepositoryImpl masteryRepository = MasteryRepositoryImpl(
    () async => database.db,
    clock,
  );
  late final LoadMasteryContentUseCase masteryContent =
      LoadMasteryContentUseCase(epreuve, rules);
  late final MasteryItems masteryItems = MasteryItems(
    masteryContent,
    QuizTextsRepositoryImpl(dist.store),
    random: Random(masterySeed),
  );
  late final LoadMasteryUseCase loadMastery = LoadMasteryUseCase(
    masteryContent,
    surahFacts,
    masteryRepository,
    progress,
    clock,
  );
  late final StartMasteryUseCase startMastery = StartMasteryUseCase(
    masteryContent,
    masteryItems,
    masteryRepository,
    progress,
    clock,
    random: Random(masterySeed),
  );
  late final RecordMasteryAnswerUseCase recordMastery =
      RecordMasteryAnswerUseCase(
        progress,
        clock,
        masteryItems,
        masteryRepository,
      );

  late final MasteryServices mastery = MasteryServices(
    repository: masteryRepository,
    content: masteryContent,
    load: loadMastery,
    start: startMastery,
    record: recordMastery,
    audio: () => audio,
  );

  late final MemorisationRepositoryImpl memorisationRepository =
      MemorisationRepositoryImpl(dist.store);

  /// The recitation the screens use; none by default.
  ReminderAudio? audio;

  /// The recitation files; none by default.
  QuizAudioStorageRepository? audioStorage;

  late final MemorisationServices memorisation = MemorisationServices(
    load: LoadMemorisationUseCase(memorisationRepository, surahFacts, progress),
    start: StartMemorisationUseCase(
      memorisationRepository,
      surahFacts,
      QuizTextsRepositoryImpl(dist.store),
      rules,
      progress,
      clock,
      random: Random(29),
    ),
    audio: () => audio,
    storage: () async => audioStorage,
  );
  late final StartCollectionUseCase startCollection = StartCollectionUseCase(
    surahFacts,
    rules,
    progress,
    clock,
    random: Random(19),
  );
  late final StartChallengeUseCase _startChallenge = StartChallengeUseCase(
    recits,
    surahFacts,
    rules,
    progress,
    clock,
    random: Random(31),
  );
  late final ChallengeServices challenge = ChallengeServices(
    load: LoadChallengeUseCase(surahFacts, progress, rules),
    start: _startChallenge,
    record: RecordChallengeAnswerUseCase(progress, clock, _startChallenge),
    finish: FinishChallengeUseCase(progress),
  );

  late final PracticeActivityRepositoryImpl practiceActivity =
      PracticeActivityRepositoryImpl(
        DailyActivityLocalDataSource(() async => database.db),
      );
  late final LoadPracticeSummaryUseCase practiceSummary =
      LoadPracticeSummaryUseCase(practiceActivity, rules, clock);

  /// The reading goals « Tous mes chiffres » counts; none by default.
  final FakeReadingGoalRepository readingGoals = FakeReadingGoalRepository();

  late final PerformanceServices performance = () {
    final figures = PerformanceRepositoryImpl(() async => database.db);
    return PerformanceServices(
      load: LoadPerformanceUseCase(
        performance: figures,
        practice: practiceSummary,
        recits: recits,
        progress: progress,
        collection: collection,
        rules: rules,
        clock: clock,
      ),
      calendar: LoadPracticeCalendarUseCase(practiceActivity, rules, clock),
      questionsPerDay: LoadQuestionsPerDayUseCase(figures, clock),
      reading: LoadReadingFiguresUseCase(readingGoals, clock),
      badges: CheckBadgesUseCase(
        badges: BadgeRepositoryImpl(() async => database.db),
        performance: figures,
        activity: practiceActivity,
        practice: practiceSummary,
        progress: progress,
        collection: collection,
        rules: rules,
        clock: clock,
      ),
    );
  }();

  late final DevineRepositoryImpl devine = DevineRepositoryImpl(dist.store);

  /// Whether a duel keeps the screen on.
  bool awake = false;

  late final DuelServices duel = DuelServices(
    draw: DrawDuelUseCase(
      recits,
      surahFacts,
      devine,
      QuizTextsRepositoryImpl(dist.store),
      random: Random(37),
    ),
    save: SaveDuelUseCase(DuelRepositoryImpl(() async => database.db), clock),
    keepAwake: (on) async => awake = on,
  );
  late final StartQuickRoundUseCase startQuickRound = StartQuickRoundUseCase(
    recits,
    rules,
    progress,
    clock,
    random: Random(13),
  );
  late final PickDailyQuestionUseCase pickDaily = PickDailyQuestionUseCase(
    recits,
    progress,
  );
  late final StartDailyQuestionUseCase startDaily = StartDailyQuestionUseCase(
    recits,
    rules,
    progress,
    clock,
    random: Random(17),
  );
  late final RecordAnswerUseCase record = RecordAnswerUseCase(progress, clock);
  late final SaveHelpUseCase saveHelp = SaveHelpUseCase(progress);

  final FakeQuizSettingsRepository settings = FakeQuizSettingsRepository();
  final FakeQuizReminderSink reminders = FakeQuizReminderSink();

  late final SyncQuizReminderUseCase syncReminder = SyncQuizReminderUseCase(
    settings: settings,
    content: QuizContentRepositoryImpl(
      installer: QuizContentInstaller(
        source: FileQuizContentSource(Directory('docs/quiz/dist')),
        store: dist.store,
        packIds: QuizFeatures.requiredPackIds(),
      ),
      store: dist.store,
    ),
    recits: recits,
    rules: rules,
    texts: QuizTextsRepositoryImpl(dist.store),
    progress: progress,
    clock: clock,
    sink: reminders,
  );

  QuizGameHarness._(this.dist, this.database, this.now);

  /// Monday 14 December 2026, 10:00 local time.
  static Future<QuizGameHarness> create({
    List<String> packIds = const ['regles', 'textes', 'recits'],
    Set<String> enabledGames = const {},
  }) async => QuizGameHarness._(
    await InstalledDist.create(packIds: packIds, enabledGames: enabledGames),
    await TestDatabase.open(),
    DateTime(2026, 12, 14, 10),
  );

  Future<void> dispose() async {
    await database.dispose();
    await dist.dispose();
  }

  void nextDay([int days = 1]) {
    now = DateTime(now.year, now.month, now.day + days, 10);
  }

  /// Answers the current turn right or wrong.
  Future<RecordAnswerResult> answer(
    QuizSession session, {
    required bool correct,
    RecordAnswerUseCase? recorder,
  }) {
    final entry = session.current!;
    final item = session.items[entry.itemIndex];
    final index = correct
        ? item.correctIndex
        : item.choices.indexWhere((choice) => !choice.correct);
    return (recorder ?? record)(
      sessionId: session.id,
      entry: entry,
      chosenIndex: index,
    );
  }
}

/// Quiz services over the harness, for page tests.
extension QuizGameHarnessServices on QuizGameHarness {
  QuizServices get services {
    final practice = practiceSummary;
    return QuizServices(
      textsRepository: QuizTextsRepositoryImpl(dist.store),
      recits: recits,
      rules: rules,
      progress: progress,
      clock: this.clock,
      startManche: startManche,
      startRevision: startRevision,
      startQuickRound: startQuickRound,
      startDailyQuestion: startDaily,
      countDueReviews: CountDueReviewsUseCase(recits, progress, this.clock),
      practiceSummary: practice,
      quizHome: LoadQuizHomeUseCase(
        recits,
        rules,
        progress,
        this.clock,
        practice,
        collection: collection,
        memorisation: memorisation.load,
        challenge: challenge.load,
      ),
      collection: collection,
      startCollection: startCollection,
      surahTests: surahTests,
      mastery: mastery,
      memorisation: memorisation,
      challenge: challenge,
      duel: duel,
      performance: performance,
      settings: settings,
      syncReminder: syncReminder,
      resetQuiz: ResetQuizUseCase(progress, settings, syncReminder),
      medals: LoadMedalsUseCase(recits, progress, settings),
      recordAnswer: record,
      saveHelp: saveHelp,
      recitOverview: LoadRecitOverviewUseCase(recits, progress),
    );
  }
}
