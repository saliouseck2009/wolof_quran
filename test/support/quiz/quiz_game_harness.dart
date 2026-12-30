import 'dart:io';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/quiz/quiz_clock.dart';
import 'package:wolof_quran/core/quiz/quiz_sounds.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_installer.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_source.dart';
import 'package:wolof_quran/data/repositories/free_reading_repository_impl.dart';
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
import 'package:wolof_quran/data/repositories/quiz/mastery_repository_impl.dart';
import 'package:wolof_quran/domain/usecases/quiz/mastery_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/numbers_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/prayer_goal_usecases.dart';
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

import '../fake_progress_backup.dart';
import '../fake_reading_goal_repository.dart';
import 'fake_quiz_settings.dart';
import 'fake_surah_sound.dart';
import 'installed_dist.dart';
import 'test_database.dart';

/// The real content, a real sqlite and a clock the test moves.
class QuizGameHarness {
  final InstalledDist dist;
  final TestDatabase database;
  DateTime now;

  /// The language of the quiz, read at each load as in the app.
  String language = 'fr';

  late final QuizClock clock = QuizClock(clock: Clock(() => now));
  late final RecitsRepositoryImpl recits = RecitsRepositoryImpl(
    dist.store,
    language: () async => language,
  );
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
    texts: textsRepository,
    random: Random(11),
  );
  late final SurahFactsRepositoryImpl surahFacts = SurahFactsRepositoryImpl(
    dist.store,
    language: () async => language,
  );
  late final LoadCollectionUseCase collection = LoadCollectionUseCase(
    surahFacts,
    progress,
    masteryRepository,
    rules,
    clock,
  );
  late final EpreuveRepositoryImpl epreuve = EpreuveRepositoryImpl(
    dist.store,
    language: () async => language,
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
    textsRepository,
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
  late final RecordVerseAnswerUseCase recordMastery = RecordVerseAnswerUseCase(
    progress,
    clock,
    masteryItems,
    masteryRepository,
  );

  /// One for every game, as in the app: its texts are read once.
  late final QuizTextsRepositoryImpl textsRepository = QuizTextsRepositoryImpl(
    dist.store,
    language: () async => language,
  );

  late final NumberItems numberItems = NumberItems(
    surahFacts,
    textsRepository,
    random: Random(masterySeed),
  );
  late final NumbersServices numbers = NumbersServices(
    repository: masteryRepository,
    start: StartNumbersUseCase(
      surahFacts,
      rules,
      numberItems,
      masteryRepository,
      progress,
      clock,
      random: Random(masterySeed),
    ),
    record: RecordNumberAnswerUseCase(
      progress,
      clock,
      numberItems,
      masteryRepository,
    ),
  );

  /// The audio of the imam, on the phone unless a test says otherwise.
  final FakeSurahSounds sounds = FakeSurahSounds();
  final FakeClipPlayer clips = FakeClipPlayer();

  late final MasteryServices mastery = MasteryServices(
    repository: masteryRepository,
    content: masteryContent,
    load: loadMastery,
    prayer: LoadPrayerGoalUseCase(loadMastery, rules),
    start: startMastery,
    record: recordMastery,
    audio: () => audio,
    sounds: sounds,
    clips: clips,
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
      textsRepository,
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
    collection,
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
  late final FreeReadingRepositoryImpl freeReading = FreeReadingRepositoryImpl(
    () async => database.db,
  );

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
      reading: LoadReadingFiguresUseCase(readingGoals, freeReading, clock),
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

  late final DevineRepositoryImpl devine = DevineRepositoryImpl(
    dist.store,
    language: () async => language,
  );

  /// Whether a duel keeps the screen on.
  bool awake = false;

  late final DuelServices duel = DuelServices(
    draw: DrawDuelUseCase(
      recits,
      surahFacts,
      devine,
      textsRepository,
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

  /// A recitation is heard: the quiz makes no sound over it.
  bool reciting = false;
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
    texts: textsRepository,
    progress: progress,
    clock: clock,
    sink: reminders,
  );

  QuizGameHarness._(this.dist, this.database, this.now);

  /// Monday 14 December 2026, 10:00 local time.
  static Future<QuizGameHarness> create({
    List<String> packIds = const ['regles', 'textes', 'recits'],
    Set<String> enabledGames = const {},
    bool asPublished = false,
  }) async {
    registerFakeBackups();
    // As in main.dart: the home writes the letters of the days.
    await initializeDateFormatting();
    return QuizGameHarness._(
      await InstalledDist.create(
        packIds: packIds,
        enabledGames: enabledGames,
        asPublished: asPublished,
      ),
      await TestDatabase.open(),
      DateTime(2026, 12, 14, 10),
    );
  }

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
      textsRepository: textsRepository,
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
        mastery: loadMastery,
        prayer: mastery.prayer,
      ),
      collection: collection,
      startCollection: startCollection,
      numbers: numbers,
      mastery: mastery,
      memorisation: memorisation,
      challenge: challenge,
      duel: duel,
      performance: performance,
      settings: settings,
      sounds: QuizSounds(isReciting: () => reciting),
      syncReminder: syncReminder,
      resetQuiz: ResetQuizUseCase(progress, settings, syncReminder),
      medals: LoadMedalsUseCase(recits, progress, settings),
      recordAnswer: record,
      saveHelp: saveHelp,
      recitOverview: LoadRecitOverviewUseCase(recits, progress),
    );
  }
}
