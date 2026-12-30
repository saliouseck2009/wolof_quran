import 'package:equatable/equatable.dart';

/// When the daily reminder comes (`regles.rappel_heures`).
enum ReminderMoment {
  fajr('fajr'),
  midi('midi'),
  soir('soir');

  /// Key in `rappel_heures` and in the texts (`qdj_fajr_titre`).
  final String id;

  const ReminderMoment(this.id);

  static ReminderMoment fromId(String? id) =>
      values.firstWhere((m) => m.id == id, orElse: () => fajr);

  /// Whose words suit a time chosen freely: « Après la prière » early,
  /// « Avant de dormir » late, the neutral ones in between.
  static ReminderMoment around(int minutesOfDay) =>
      switch (minutesOfDay ~/ 60) {
        >= 4 && < 8 => fajr,
        >= 8 && < 20 => midi,
        _ => soir,
      };
}

/// The quiz settings of the user (FunReglages) and what the quiz already
/// showed once (the reminder offer, new medals).
class QuizSettings extends Equatable {
  final bool reminderEnabled;
  final ReminderMoment reminderMoment;

  /// The time chosen freely, in minutes after midnight; null for the time of
  /// [reminderMoment] in the rules.
  final int? reminderMinutes;

  /// FunRappel was offered after the first round: never again.
  final bool reminderOffered;

  /// Haptic feedback on answers.
  final bool vibrations;

  /// Short sounds on answers and medals: only for who asks for them.
  final bool sounds;

  /// « Retirer une réponse » and « Voir le verset » in every game.
  final bool helps;

  /// Stories whose « Nouvelle médaille » was shown.
  final Set<String> medalsSeen;

  /// « Seulement en Wi-Fi » for the Devine lots; null until the user
  /// chooses, then `regles.audio.wifi_seulement_par_defaut` applies.
  final bool? audioWifiOnly;

  /// « Garder les versets écoutés »: off removes the cached verses that
  /// belong to no Devine lot.
  final bool keepListenedVerses;

  /// Juz downloaded on purpose (FunAudioJuz): kept whatever
  /// [keepListenedVerses] says.
  final Set<int> downloadedJuz;

  /// Juz whose download was offered before a game: never twice.
  final Set<int> offeredJuz;

  /// The timer of the challenge; null until the user chooses, then
  /// `regles.jeux.defi.chrono_par_defaut` applies.
  final bool? challengeTimer;

  /// First names of the last duel, players one and two; they stay on the
  /// phone.
  final (String, String) duelNames;

  const QuizSettings({
    this.reminderEnabled = false,
    this.reminderMoment = ReminderMoment.fajr,
    this.reminderMinutes,
    this.reminderOffered = false,
    this.vibrations = true,
    this.sounds = false,
    this.helps = true,
    this.medalsSeen = const {},
    this.audioWifiOnly,
    this.keepListenedVerses = false,
    this.downloadedJuz = const {},
    this.offeredJuz = const {},
    this.challengeTimer,
    this.duelNames = ('', ''),
  });

  /// « Seulement en Wi-Fi » as it applies, with the rules' default.
  bool wifiOnly(bool byDefault) => audioWifiOnly ?? byDefault;

  /// The timer of the challenge as it applies, with the rules' default.
  bool timed(bool byDefault) => challengeTimer ?? byDefault;

  QuizSettings copyWith({
    bool? reminderEnabled,
    ReminderMoment? reminderMoment,
    int? Function()? reminderMinutes,
    bool? reminderOffered,
    bool? vibrations,
    bool? sounds,
    bool? helps,
    Set<String>? medalsSeen,
    bool? audioWifiOnly,
    bool? keepListenedVerses,
    Set<int>? downloadedJuz,
    Set<int>? offeredJuz,
    bool? challengeTimer,
    (String, String)? duelNames,
  }) => QuizSettings(
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    reminderMoment: reminderMoment ?? this.reminderMoment,
    reminderMinutes: reminderMinutes == null
        ? this.reminderMinutes
        : reminderMinutes(),
    reminderOffered: reminderOffered ?? this.reminderOffered,
    vibrations: vibrations ?? this.vibrations,
    sounds: sounds ?? this.sounds,
    helps: helps ?? this.helps,
    medalsSeen: medalsSeen ?? this.medalsSeen,
    audioWifiOnly: audioWifiOnly ?? this.audioWifiOnly,
    keepListenedVerses: keepListenedVerses ?? this.keepListenedVerses,
    downloadedJuz: downloadedJuz ?? this.downloadedJuz,
    offeredJuz: offeredJuz ?? this.offeredJuz,
    challengeTimer: challengeTimer ?? this.challengeTimer,
    duelNames: duelNames ?? this.duelNames,
  );

  @override
  List<Object?> get props => [
    reminderEnabled,
    reminderMoment,
    reminderMinutes,
    reminderOffered,
    vibrations,
    sounds,
    helps,
    medalsSeen,
    audioWifiOnly,
    keepListenedVerses,
    downloadedJuz,
    offeredJuz,
    challengeTimer,
    duelNames,
  ];
}
