import 'package:equatable/equatable.dart';

import '../../entities/quiz/quiz_features.dart';
import '../../repositories/quiz/mastery_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import 'mastery_usecases.dart';

/// « Comprendre ma prière »: the meaning of the surahs recited the most in
/// prayer. Each one follows its own mastery path; the goal only gathers
/// them and stores nothing.
class PrayerGoal extends Equatable {
  /// Al-Fatiha, recited in every prayer, then the last ten surahs from
  /// An-Nas up to Al-Fil: the order they are learned in.
  static const List<int> surahs = [
    1,
    ...[114, 113, 112, 111, 110, 109, 108, 107, 106, 105],
  ];

  /// The most verses a day the goal ever asks: one step of a surah.
  static const int _maxPerDay = 7;

  /// Days kept at the end of Ramadan: a verse is confirmed on a later day
  /// than it was learned, and the month may have 29 days.
  static const int _lastDays = 2;

  /// The path of each of the [surahs], in the same order.
  final List<MasteryOverview> paths;

  const PrayerGoal(this.paths);

  int get total => paths.length;

  /// Surahs whose medal is won.
  int get earned => paths.where((path) => path.medalAt != null).length;

  bool get started => paths.any((path) => path.started);

  bool get isComplete => earned == total;

  int _sum(int Function(MasteryOverview path) of) =>
      paths.fold(0, (sum, path) => sum + of(path));

  int get verses => _sum((path) => path.total);

  // A surah won is known, even if the player learns it again another way.
  int get learned =>
      _sum((path) => path.medalAt == null ? path.learned : path.total);
  int get confirmed =>
      _sum((path) => path.medalAt == null ? path.confirmed : path.total);

  /// The day of the last medal, null before.
  DateTime? get completedAt => isComplete
      ? paths
            .map((path) => path.medalAt!)
            .reduce((a, b) => a.isAfter(b) ? a : b)
      : null;

  /// The surah to go on with: something waits today, else the one being
  /// learned, else the first to start, else the one to confirm tomorrow.
  /// Null when nothing is left.
  MasteryOverview? get next {
    MasteryOverview? first(bool Function(MasteryOverview path) test) =>
        paths.where(test).firstOrNull;
    return first((path) => path.toConfirm > 0 || path.toCheck > 0) ??
        first((path) => path.started && path.openStep != null) ??
        first((path) => path.openStep != null) ??
        first((path) => path.next == MasteryNextKind.comeBack);
  }

  /// The surah advised after [surah]: the first one after it without a
  /// medal, then back from Al-Fatiha. Null when [surah] is not one of them
  /// or when it was the last to win.
  MasteryOverview? nextAfter(int surah) {
    final index = paths.indexWhere((path) => path.surah == surah);
    if (index < 0) return null;
    return [
      ...paths.skip(index + 1),
      ...paths.take(index),
    ].where((path) => path.medalAt == null).firstOrNull;
  }

  /// Verses to learn each day to know them all at the Korité, with
  /// [daysLeft] days of Ramadan left, today included. Null once they are all
  /// learned, and when it would be too many: the goal never hurries.
  int? versesPerDay(int daysLeft) {
    final left = verses - learned;
    final days = daysLeft - _lastDays;
    if (left == 0 || days < 1) return null;
    final perDay = (left / days).ceil();
    return perDay <= _maxPerDay ? perDay : null;
  }

  @override
  List<Object?> get props => [paths];
}

/// Its surahs are learned in the mastery path: both must be open.
Future<bool> _isOpen(QuizRulesRepository rules) async {
  final features = QuizFeatures(await rules.rules());
  return features.isAvailable(QuizFeature.prayerGoal) &&
      features.isAvailable(QuizFeature.mastery);
}

class LoadPrayerGoalUseCase {
  final LoadMasteryUseCase _load;
  final QuizRulesRepository _rules;

  LoadPrayerGoalUseCase(this._load, this._rules);

  /// Null when the goal is closed.
  Future<PrayerGoal?> call() async => await _isOpen(_rules)
      ? PrayerGoal(await _load.several(PrayerGoal.surahs))
      : null;
}

/// The surahs of the goal already won, for the home of the app: reads none
/// of the quiz content.
class CountPrayerSurahsUseCase {
  final MasteryRepository _mastery;
  final QuizRulesRepository _rules;

  CountPrayerSurahsUseCase(this._mastery, this._rules);

  /// Null when the goal is closed.
  Future<int?> call() async {
    if (!await _isOpen(_rules)) return null;
    final medals = await _mastery.medals();
    return PrayerGoal.surahs.where(medals.containsKey).length;
  }
}
