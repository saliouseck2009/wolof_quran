import 'package:equatable/equatable.dart';

/// Whether a game is switched on, and from which rollout wave.
class QuizGameRule extends Equatable {
  final bool active;
  final int? wave;

  const QuizGameRule({required this.active, this.wave});

  @override
  List<Object?> get props => [active, wave];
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

  const QuizRules({
    required this.reviewStepsDays,
    required this.errorReturnStep,
    required this.hintKeepsStep,
    required this.stars,
    required this.games,
    required this.activeWaves,
  });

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
      'recits': QuizGameRule(active: true, wave: 1),
      'revision': QuizGameRule(active: true, wave: 1),
    },
    activeWaves: {1},
  );

  /// True when [gameId] is active and its wave is open.
  bool isGameEnabled(String gameId) {
    final game = games[gameId];
    if (game == null || !game.active) return false;
    final wave = game.wave;
    return wave == null || activeWaves.contains(wave);
  }

  @override
  List<Object?> get props => [
    reviewStepsDays,
    errorReturnStep,
    hintKeepsStep,
    stars,
    games,
    activeWaves,
  ];
}
