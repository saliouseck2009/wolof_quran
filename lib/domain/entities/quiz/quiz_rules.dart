import 'package:equatable/equatable.dart';

import 'duel_match.dart';
import 'quiz_badge.dart';

/// Whether a game is switched on, and from which rollout wave.
class QuizGameRule extends Equatable {
  final bool active;
  final int? wave;

  /// Questions in one game, when the pack gives a single number
  /// (`manche_rapide.questions`).
  final int? questionCount;
  final int? promotionScore;

  /// Sizes to choose from (`memorisation.questions`: `[10, 20, 40]`).
  final List<int>? questionCounts;

  /// Verses to hear before questions (`apres_ecoute.versets_min`).
  final int? minVerses;

  /// App languages the feature is shown in (`rappels.langues`); null when
  /// the pack gives none.
  final List<String>? languages;

  /// Mistakes that end a game (`defi.vies`).
  final int? lives;

  /// Seconds to answer (`defi.chrono_s`).
  final int? timerSeconds;

  /// `defi.chrono_par_defaut`.
  final bool? timerByDefault;

  /// `duel.points_juste` and `duel.bonus_rapidite`.
  final int? rightPoints;
  final int? speedBonus;

  const QuizGameRule({
    required this.active,
    this.wave,
    this.questionCount,
    this.questionCounts,
    this.promotionScore,
    this.minVerses,
    this.languages,
    this.lives,
    this.timerSeconds,
    this.timerByDefault,
    this.rightPoints,
    this.speedBonus,
  });

  @override
  List<Object?> get props => [
    active,
    wave,
    questionCount,
    questionCounts,
    promotionScore,
    minVerses,
    languages,
    lives,
    timerSeconds,
    timerByDefault,
    rightPoints,
    speedBonus,
  ];
}

/// The surah test (`epreuve`): how many questions, what it takes to pass.
class SurahTestRules extends Equatable {
  /// Share of right answers to pass, rounded up (0.8: 7 out of 8).
  final double threshold;

  /// Up to this many verses, every playable verse is asked.
  final int allUpToVerses;

  /// Questions of a longer test, or of each part.
  final int questionCount;

  /// A longer surah is cut in parts of this many verses.
  final int partVerses;

  const SurahTestRules({
    this.threshold = 0.8,
    this.allUpToVerses = 11,
    this.questionCount = 8,
    this.partVerses = 60,
  });

  /// Right answers needed out of [questions].
  static int passScore(double threshold, int questions) =>
      (threshold * questions - 1e-9).ceil().clamp(1, questions);

  @override
  List<Object?> get props => [
    threshold,
    allUpToVerses,
    questionCount,
    partVerses,
  ];
}

/// The mastery path of a surah (`maitrise`): the size of a step and the
/// choices of a question. What it takes to know a verse is not a setting.
class MasteryRules extends Equatable {
  /// A step holds at most this many verses…
  final int stepVerses;

  /// … and this many Arabic words, unless a single verse has more.
  final int stepWords;

  final int choices;

  /// Choices for a verse of more than [longVerseWords] Arabic words.
  final int longChoices;
  final int longVerseWords;

  /// A confirmation asks at most this many questions; the others come in
  /// the next one.
  final int confirmationMax;

  /// Days before each check of what is confirmed (`[30, 90, 180]`).
  final List<int> checkDays;

  /// A check asks at most this many questions.
  final int checkMax;

  const MasteryRules({
    this.stepVerses = 7,
    this.stepWords = 90,
    this.choices = 4,
    this.longChoices = 3,
    this.longVerseWords = 30,
    this.confirmationMax = 20,
    this.checkDays = const [30, 90, 180],
    this.checkMax = 10,
  });

  @override
  List<Object?> get props => [
    stepVerses,
    stepWords,
    choices,
    longChoices,
    longVerseWords,
    confirmationMax,
    checkDays,
    checkMax,
  ];
}

/// The rules of the `regles` pack used by the app. Every threshold comes
/// from here; [QuizRules.defaults] holds the same values for when the pack
/// is missing.
class QuizRules extends Equatable {
  /// Revision steps in days: `[1, 3, 7, 21]`.
  final List<int> reviewStepsDays;

  /// 1-based step a card goes back to after a mistake.
  final int errorReturnStep;

  /// A right answer with help keeps the card on its step.
  final bool hintKeepsStep;

  /// Star descriptions by star count (`"3": "tout trouvé seul"`), kept to
  /// be frozen with a session.
  final Map<int, String> stars;

  final Map<String, QuizGameRule> games;
  final Set<int> activeWaves;

  /// Missed days filled per calendar week (`jours_de_pratique`).
  final int gracePerWeek;

  /// Time of the daily reminder by moment (`rappel_heures`): minutes after
  /// midnight, by `fajr`, `midi`, `soir`.
  final Map<String, int> reminderMinutes;

  final SurahTestRules surahTest;

  final MasteryRules mastery;

  /// What it takes to earn each badge (`badges`).
  final BadgeRules badges;

  /// Devine lots wait for Wi-Fi until the user says otherwise
  /// (`audio.wifi_seulement_par_defaut`).
  final bool audioWifiOnlyByDefault;

  const QuizRules({
    required this.reviewStepsDays,
    required this.errorReturnStep,
    required this.hintKeepsStep,
    required this.stars,
    required this.games,
    required this.activeWaves,
    this.gracePerWeek = 1,
    this.reminderMinutes = _defaultReminderMinutes,
    this.audioWifiOnlyByDefault = true,
    this.surahTest = const SurahTestRules(),
    this.mastery = const MasteryRules(),
    this.badges = const BadgeRules(),
  });

  static const Map<String, int> _defaultReminderMinutes = {
    'fajr': 6 * 60 + 30,
    'midi': 13 * 60,
    'soir': 20 * 60 + 30,
  };

  static const QuizRules defaults = QuizRules(
    reviewStepsDays: [1, 3, 7, 21],
    errorReturnStep: 1,
    hintKeepsStep: true,
    stars: {
      1: 'au moins une erreur',
      2: 'au moins un coup de pouce, aucune erreur',
      3: 'tout trouvé seul',
    },
    games: {
      'question_du_jour': QuizGameRule(active: true, wave: 1),
      'recits': QuizGameRule(active: true, wave: 1),
      'manche_rapide': QuizGameRule(active: true, wave: 1, questionCount: 3),
      'revision': QuizGameRule(active: true, wave: 1),
      'devine': QuizGameRule(
        active: false,
        wave: 2,
        questionCount: 10,
        promotionScore: 8,
      ),
    },
    activeWaves: {1},
    gracePerWeek: 1,
    reminderMinutes: _defaultReminderMinutes,
  );

  /// Minutes after midnight of the reminder at [moment].
  int reminderMinutesOf(String moment) =>
      reminderMinutes[moment] ?? _defaultReminderMinutes[moment] ?? 6 * 60;

  /// App languages the reminders are shown in: `jeux.rappels.langues`,
  /// French only when the pack gives none.
  Set<String> get reminderLanguages =>
      (games['rappels']?.languages ?? const ['fr']).toSet();

  /// True when [gameId] is active and its wave is open.
  bool isGameEnabled(String gameId) {
    final game = games[gameId];
    if (game == null || !game.active) return false;
    final wave = game.wave;
    return wave == null || activeWaves.contains(wave);
  }

  /// Questions of a quick round (`jeux.manche_rapide.questions`).
  int get quickRoundQuestionCount {
    final count = games['manche_rapide']?.questionCount;
    return count != null && count > 0
        ? count
        : defaults.games['manche_rapide']!.questionCount!;
  }

  /// Questions of a collection training
  /// (`jeux.collection.entrainement_questions`).
  int get collectionQuestionCount {
    final count = games['collection']?.questionCount;
    return count != null && count > 0 ? count : 10;
  }

  /// Sizes of a memorisation series (`jeux.memorisation.questions`).
  List<int> get memorisationQuestionCounts {
    final counts = games['memorisation']?.questionCounts;
    return counts != null && counts.isNotEmpty ? counts : const [10, 20, 40];
  }

  /// Mistakes that end a challenge (`jeux.defi.vies`).
  int get challengeLives {
    final lives = games['defi']?.lives;
    return lives != null && lives > 0 && lives <= 5 ? lives : 3;
  }

  /// Seconds to answer in a challenge with its timer
  /// (`jeux.defi.chrono_s`).
  int get challengeTimerSeconds {
    final seconds = games['defi']?.timerSeconds;
    return seconds != null && seconds >= 5 ? seconds : 15;
  }

  /// Lengths of a duel to choose from (`jeux.duel.questions`).
  List<int> get duelQuestionCounts {
    final counts = games['duel']?.questionCounts;
    return counts == null || counts.isEmpty ? const [5, 10] : counts;
  }

  /// Points and time of a duel; an absurd value keeps its default.
  DuelRules get duel {
    const defaults = DuelRules();
    final rule = games['duel'];
    final seconds = rule?.timerSeconds;
    final right = rule?.rightPoints;
    final bonus = rule?.speedBonus;
    return DuelRules(
      right: right != null && right > 0 ? right : defaults.right,
      speedBonus: bonus != null && bonus >= 0 ? bonus : defaults.speedBonus,
      questionTime: seconds != null && seconds >= 5
          ? Duration(seconds: seconds)
          : defaults.questionTime,
    );
  }

  /// `jeux.defi.chrono_par_defaut`, until the player chooses.
  bool get challengeTimerByDefault => games['defi']?.timerByDefault ?? false;

  int get devineQuestionCount {
    final count = games['devine']?.questionCount;
    return count != null && count > 0 ? count : 10;
  }

  int get devinePromotionScore {
    final score = games['devine']?.promotionScore;
    return score != null && score > 0 && score <= devineQuestionCount
        ? score
        : 8;
  }

  /// Questions after a listened passage (`jeux.apres_ecoute.questions`).
  int get afterListeningQuestionCount {
    final count = games['apres_ecoute']?.questionCount;
    return count != null && count > 0 ? count : 2;
  }

  /// Consecutive verses heard before the questions
  /// (`jeux.apres_ecoute.versets_min`).
  int get afterListeningMinVerses {
    final count = games['apres_ecoute']?.minVerses;
    return count != null && count > 0 ? count : 5;
  }

  @override
  List<Object?> get props => [
    reviewStepsDays,
    errorReturnStep,
    hintKeepsStep,
    stars,
    games,
    activeWaves,
    gracePerWeek,
    reminderMinutes,
    audioWifiOnlyByDefault,
    surahTest,
    mastery,
    badges,
  ];
}
