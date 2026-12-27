import '../../../core/quiz/quiz_clock.dart';
import '../../../core/quiz/quiz_sounds.dart';
import '../../../core/quiz/verse_text_service.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/recits_catalog.dart';
import '../../../domain/repositories/quiz/quiz_audio_storage_repository.dart';
import '../../../domain/repositories/quiz/quiz_progress_repository.dart';
import '../../../domain/repositories/quiz/quiz_rules_repository.dart';
import '../../../domain/repositories/quiz/quiz_settings_repository.dart';
import '../../../domain/repositories/quiz/quiz_texts_repository.dart';
import '../../../domain/repositories/quiz/recits_repository.dart';
import '../../../domain/usecases/practice_activity_usecases.dart';
import '../../../domain/usecases/quiz/challenge_usecases.dart';
import '../../../domain/usecases/quiz/collection_usecases.dart';
import '../../../domain/usecases/quiz/daily_question_usecases.dart';
import '../../../domain/usecases/quiz/duel_usecases.dart';
import '../../../domain/usecases/quiz/mastery_usecases.dart';
import '../../../domain/usecases/quiz/numbers_usecases.dart';
import '../../../domain/usecases/quiz/prayer_goal_usecases.dart';
import '../../../domain/usecases/quiz/medal_usecases.dart';
import '../../../domain/usecases/quiz/memorisation_usecases.dart';
import '../../../domain/usecases/quiz/badge_usecases.dart';
import '../../../domain/usecases/quiz/performance_usecases.dart';
import '../../../domain/usecases/quiz/quiz_game_usecases.dart';
import '../../../domain/usecases/quiz/quiz_home_usecase.dart';
import '../../../domain/usecases/quiz/quiz_reminder_usecases.dart';
import '../../../domain/usecases/quiz/recit_overview_usecase.dart';
import '../../../domain/usecases/quiz/reset_quiz_usecase.dart';
import '../../../domain/repositories/quiz/mastery_repository.dart';
import '../../../domain/repositories/quiz/surah_sound_repository.dart';
import '../../../core/services/quiz_clip_player.dart';
import '../../../core/services/reminder_audio.dart';
import '../../../service_locator.dart';

/// What the quiz screens use, in one place: registered in the service
/// locator, replaced by fakes in tests.
class QuizServices {
  final QuizTextsRepository textsRepository;
  final RecitsRepository recits;
  final QuizRulesRepository rules;
  final QuizProgressRepository progress;
  final QuizClock clock;
  final StartMancheUseCase startManche;
  final StartRevisionUseCase startRevision;
  final StartQuickRoundUseCase startQuickRound;
  final StartDailyQuestionUseCase startDailyQuestion;
  final LoadPracticeSummaryUseCase practiceSummary;
  final CountDueReviewsUseCase countDueReviews;
  final LoadQuizHomeUseCase quizHome;
  final QuizSettingsRepository settings;
  final SyncQuizReminderUseCase syncReminder;
  final ResetQuizUseCase resetQuiz;
  final LoadMedalsUseCase medals;
  final RecordAnswerUseCase recordAnswer;
  final SaveHelpUseCase saveHelp;
  final LoadRecitOverviewUseCase recitOverview;
  final LoadCollectionUseCase? collection;
  final StartCollectionUseCase? startCollection;
  final NumbersServices? numbers;
  final MasteryServices? mastery;
  final MemorisationServices? memorisation;
  final ChallengeServices? challenge;
  final DuelServices? duel;
  final PerformanceServices? performance;

  /// The short sounds; null when they are not available (tests).
  final QuizSounds? sounds;

  const QuizServices({
    required this.textsRepository,
    required this.recits,
    required this.rules,
    required this.progress,
    required this.clock,
    required this.startManche,
    required this.startRevision,
    required this.startQuickRound,
    required this.startDailyQuestion,
    required this.practiceSummary,
    required this.countDueReviews,
    required this.quizHome,
    required this.settings,
    required this.syncReminder,
    required this.resetQuiz,
    required this.medals,
    required this.recordAnswer,
    required this.saveHelp,
    required this.recitOverview,
    this.collection,
    this.startCollection,
    this.numbers,
    this.mastery,
    this.memorisation,
    this.challenge,
    this.duel,
    this.performance,
    this.sounds,
  });

  static QuizServices get registered => locator<QuizServices>();

  /// The sounds, when the user switched them on.
  Future<QuizSounds?> activeSounds() async =>
      (await settings.settings()).sounds ? sounds : null;

  /// Texts and stories of the installed content, and the settings that
  /// change the games.
  Future<QuizResources> resources() async {
    final catalog = await recits.catalog();
    final quizSettings = await settings.settings();
    return QuizResources(
      texts: await textsRepository.texts(),
      catalog: catalog,
      verses: VerseTextService(translation: catalog.translation),
      helpsEnabled: quizSettings.helps,
      vibrations: quizSettings.vibrations,
      sounds: quizSettings.sounds ? sounds : null,
    );
  }
}

/// What learning the numbers of the surahs uses besides the engine.
class NumbersServices {
  final MasteryRepository repository;
  final StartNumbersUseCase start;
  final RecordNumberAnswerUseCase record;

  const NumbersServices({
    required this.repository,
    required this.start,
    required this.record,
  });
}

/// What the mastery path uses besides the engine.
class MasteryServices {
  final MasteryRepository repository;
  final LoadMasteryContentUseCase content;
  final LoadMasteryUseCase load;

  /// « Comprendre ma prière », some of these surahs.
  final LoadPrayerGoalUseCase prayer;
  final StartMasteryUseCase start;
  final RecordMasteryAnswerUseCase record;

  /// The recitation and the tafsir; null when they are not available
  /// (tests).
  final ReminderAudio? Function() audio;

  /// The audio of the imam, to learn by ear, and what plays it.
  final SurahSoundRepository sounds;
  final QuizClipPlayer clips;

  const MasteryServices({
    required this.repository,
    required this.content,
    required this.load,
    required this.prayer,
    required this.start,
    required this.record,
    required this.audio,
    required this.sounds,
    required this.clips,
  });

  /// The surah advised after [surah] and its name: the goal goes first when
  /// [surah] is one of its own. Null when every medal is earned.
  Future<(int, String)?> following(int surah) async {
    if ((await prayer())?.nextAfter(surah) case final next?) {
      return (next.surah, next.name);
    }
    final next = await load.nextAfter(surah);
    return next == null ? null : (next, await load.nameOf(next));
  }
}

/// What the memorisation game uses besides the engine.
class MemorisationServices {
  final LoadMemorisationUseCase load;
  final StartMemorisationUseCase start;

  /// The recitation; null when it is not available (tests).
  final ReminderAudio? Function() audio;

  /// The recitation files, to offer the juz; null when there are none.
  final Future<QuizAudioStorageRepository?> Function() storage;

  const MemorisationServices({
    required this.load,
    required this.start,
    required this.audio,
    required this.storage,
  });
}

/// What the challenge uses besides the engine.
class ChallengeServices {
  final LoadChallengeUseCase load;
  final StartChallengeUseCase start;
  final RecordChallengeAnswerUseCase record;
  final FinishChallengeUseCase finish;

  const ChallengeServices({
    required this.load,
    required this.start,
    required this.record,
    required this.finish,
  });
}

/// What the duel uses. It never records answers.
class DuelServices {
  final DrawDuelUseCase draw;
  final SaveDuelUseCase save;

  /// Keeps the screen on during a duel.
  final Future<void> Function(bool on) keepAwake;

  const DuelServices({
    required this.draw,
    required this.save,
    required this.keepAwake,
  });
}

/// What Mes performances and the badges use.
class PerformanceServices {
  final LoadPerformanceUseCase load;
  final LoadPracticeCalendarUseCase calendar;
  final LoadQuestionsPerDayUseCase questionsPerDay;
  final LoadReadingFiguresUseCase reading;
  final CheckBadgesUseCase badges;

  const PerformanceServices({
    required this.load,
    required this.calendar,
    required this.questionsPerDay,
    required this.reading,
    required this.badges,
  });
}

class QuizResources {
  final QuizTexts texts;
  final RecitsCatalog catalog;
  final VerseTextService verses;

  /// « Coups de pouce » of the quiz settings.
  final bool helpsEnabled;

  /// « Vibrations » of the quiz settings.
  final bool vibrations;

  /// « Sons » of the quiz settings: null when they are off.
  final QuizSounds? sounds;

  const QuizResources({
    required this.texts,
    required this.catalog,
    required this.verses,
    this.helpsEnabled = true,
    this.vibrations = true,
    this.sounds,
  });
}
