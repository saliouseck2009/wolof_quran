import 'package:equatable/equatable.dart';

import 'surah_facts_catalog.dart';

/// The seven badges: those of FunPerfReussites, in its order, and the whole
/// collection.
enum QuizBadge {
  /// Days of practice in a row.
  oneWeek('une_semaine'),

  /// Right answers in one challenge with lives.
  challenge('defi_reussi'),

  /// Review cards mastered.
  memory('memoire_solide'),

  /// Days of practice within a month.
  oneMonth('un_mois'),

  /// Surahs whose number is known by heart.
  halfCollection('demi_collection'),

  /// All of them.
  fullCollection('collection_complete'),

  /// Duels won by the owner of the phone.
  duelChampion('champion_duel');

  /// Name in the database and in `regles.badges`.
  final String id;

  const QuizBadge(this.id);
}

/// What it takes to earn each badge (`regles.badges`).
class BadgeRules extends Equatable {
  final int weekDays;

  /// The badge asks for more than this.
  final int challengeOver;

  final int masteredCards;

  /// [monthDays] days of practice within [monthWindow] days.
  final int monthDays;
  final int monthWindow;

  final int completedSurahs;
  final int duelsWon;

  const BadgeRules({
    this.weekDays = 7,
    this.challengeOver = 10,
    this.masteredCards = 20,
    this.monthDays = 15,
    this.monthWindow = 30,
    this.completedSurahs = 57,
    this.duelsWon = 5,
  });

  int target(QuizBadge badge) => switch (badge) {
    QuizBadge.oneWeek => weekDays,
    QuizBadge.challenge => challengeOver + 1,
    QuizBadge.memory => masteredCards,
    QuizBadge.oneMonth => monthDays,
    QuizBadge.halfCollection => completedSurahs,
    QuizBadge.fullCollection => SurahFactsCatalog.surahCount,
    QuizBadge.duelChampion => duelsWon,
  };

  @override
  List<Object?> get props => [
    weekDays,
    challengeOver,
    masteredCards,
    monthDays,
    monthWindow,
    completedSurahs,
    duelsWon,
  ];
}

/// A badge and how far the player is.
class BadgeProgress extends Equatable {
  final QuizBadge badge;

  /// Never above [target]; equal to it once earned, whatever comes after.
  final int current;
  final int target;

  /// Null until earned. A badge is never taken back.
  final DateTime? earnedAt;

  const BadgeProgress({
    required this.badge,
    required this.current,
    required this.target,
    this.earnedAt,
  });

  bool get earned => earnedAt != null;

  @override
  List<Object?> get props => [badge, current, target, earnedAt];
}
