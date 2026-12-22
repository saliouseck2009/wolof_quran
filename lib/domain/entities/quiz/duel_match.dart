import 'package:equatable/equatable.dart';

import 'session/quiz_session.dart';

/// The two halves of the screen: [one] at the bottom, the owner of the
/// phone, [two] at the top.
enum DuelPlayer {
  one,
  two;

  DuelPlayer get other => this == one ? two : one;
}

enum DuelPhase { ready, question, result, finished }

/// Points and times of a duel (`regles.jeux.duel`).
class DuelRules extends Equatable {
  /// For a right answer.
  final int right;

  /// More for the fastest right answer.
  final int speedBonus;

  final Duration questionTime;

  /// The result stays this long, then the next question comes.
  final Duration resultTime;

  const DuelRules({
    this.right = 10,
    this.speedBonus = 5,
    this.questionTime = const Duration(seconds: 20),
    this.resultTime = const Duration(seconds: 4),
  });

  @override
  List<Object?> get props => [right, speedBonus, questionTime, resultTime];
}

/// What one answer is worth.
class DuelPoints extends Equatable {
  final int right;
  final int bonus;

  const DuelPoints(this.right, this.bonus);

  static const none = DuelPoints(0, 0);

  int get total => right + bonus;

  @override
  List<Object?> get props => [right, bonus];
}

/// A duel, from « both ready » to the final score.
///
/// Pure Dart, without any access to the progress of the owner: the answers
/// of the second player must never reach it. The page gives it the time
/// ([tick]) and the touches.
class DuelMatch {
  final List<QuizItem> items;
  final DuelRules rules;

  DuelPhase _phase = DuelPhase.ready;
  bool _paused = false;
  int _index = 0;
  Duration _remaining = Duration.zero;
  final Set<DuelPlayer> _ready = {};
  final Map<DuelPlayer, ({int choice, Duration at})> _answers = {};
  final Map<DuelPlayer, int> _scores = {
    for (final p in DuelPlayer.values) p: 0,
  };
  final Map<DuelPlayer, int> _correct = {
    for (final p in DuelPlayer.values) p: 0,
  };

  DuelMatch({required this.items, required this.rules})
    : assert(items.isNotEmpty);

  DuelPhase get phase => _phase;
  bool get paused => _paused;

  /// 1-based number of the question on screen.
  int get number => _index + 1;

  QuizItem get item => items[_index];

  /// Time left for the question, or for its result.
  Duration get remaining => _remaining;

  bool isReady(DuelPlayer player) => _ready.contains(player);

  /// The answer to the question on screen, null when there is none (yet).
  int? choice(DuelPlayer player) => _answers[player]?.choice;

  int score(DuelPlayer player) => _scores[player]!;

  /// Right answers so far.
  int correct(DuelPlayer player) => _correct[player]!;

  /// Null for a tie.
  DuelPlayer? get winner {
    final gap = score(DuelPlayer.one) - score(DuelPlayer.two);
    return gap == 0
        ? null
        : gap > 0
        ? DuelPlayer.one
        : DuelPlayer.two;
  }

  void setReady(DuelPlayer player) {
    if (_phase != DuelPhase.ready) return;
    _ready.add(player);
    if (_ready.length == DuelPlayer.values.length) _ask(0);
  }

  /// [at] is when the finger touched the screen, on the clock of the
  /// system: only the order of the two touches matters. The first answer of
  /// a player is final.
  void answer(DuelPlayer player, int choice, {required Duration at}) {
    if (_phase != DuelPhase.question ||
        _paused ||
        _answers.containsKey(player)) {
      return;
    }
    _answers[player] = (choice: choice, at: at);
    if (_answers.length == DuelPlayer.values.length) _reveal();
  }

  void pause() {
    if (_phase == DuelPhase.question || _phase == DuelPhase.result) {
      _paused = true;
    }
  }

  void resume() => _paused = false;

  /// [elapsed] more time went by.
  void tick(Duration elapsed) {
    if (_paused) return;
    if (_phase != DuelPhase.question && _phase != DuelPhase.result) return;
    _remaining -= elapsed;
    if (_remaining > Duration.zero) return;
    if (_phase == DuelPhase.question) {
      _reveal();
    } else if (_index + 1 < items.length) {
      _ask(_index + 1);
    } else {
      _phase = DuelPhase.finished;
    }
  }

  /// What [player] won with the question on screen.
  DuelPoints points(DuelPlayer player) {
    if (_phase != DuelPhase.result || !_isRight(player)) return DuelPoints.none;
    final fastest =
        !_isRight(player.other) ||
        _answers[player]!.at <= _answers[player.other]!.at;
    return DuelPoints(rules.right, fastest ? rules.speedBonus : 0);
  }

  bool _isRight(DuelPlayer player) {
    final choice = _answers[player]?.choice;
    return choice != null && item.choices[choice].correct;
  }

  void _ask(int index) {
    _index = index;
    _answers.clear();
    _phase = DuelPhase.question;
    _remaining = rules.questionTime;
  }

  void _reveal() {
    _phase = DuelPhase.result;
    _remaining = rules.resultTime;
    for (final player in DuelPlayer.values) {
      final won = points(player).total;
      _scores[player] = score(player) + won;
      if (_isRight(player)) _correct[player] = correct(player) + 1;
    }
  }
}
