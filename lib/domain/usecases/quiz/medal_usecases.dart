import 'package:equatable/equatable.dart';

import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_settings_repository.dart';
import '../../repositories/quiz/recits_repository.dart';

enum MedalState { earned, inProgress, locked }

/// The medal of a story: earned once every round is finished, never
/// before; a withdrawn question never takes it back.
class RecitMedal extends Equatable {
  final Recit recit;
  final MedalState state;

  /// Rounds finished, out of [mancheCount].
  final int finishedCount;
  final int mancheCount;

  /// When the last round was first finished; null until earned.
  final DateTime? earnedAt;

  final int stars;

  /// Questions found alone in the last game of each round.
  final int foundAlone;

  /// « Nouvelle médaille » not shown yet.
  final bool isNew;

  const RecitMedal({
    required this.recit,
    required this.state,
    required this.finishedCount,
    required this.mancheCount,
    required this.earnedAt,
    required this.stars,
    required this.foundAlone,
    required this.isNew,
  });

  bool get earned => state == MedalState.earned;

  @override
  List<Object?> get props => [
    recit,
    state,
    finishedCount,
    mancheCount,
    earnedAt,
    stars,
    foundAlone,
    isNew,
  ];
}

/// The 18 story medals, in the order of the prophets.
class LoadMedalsUseCase {
  final RecitsRepository _recits;
  final QuizProgressRepository _progress;
  final QuizSettingsRepository _settings;

  LoadMedalsUseCase(this._recits, this._progress, this._settings);

  Future<List<RecitMedal>> call() async {
    final catalog = await _recits.catalog();
    final results = await _progress.mancheResults();
    final seen = (await _settings.settings()).medalsSeen;
    return [
      for (final recit in catalog.recits)
        await _medal(recit, results, seen.contains(recit.id)),
    ];
  }

  Future<RecitMedal> medal(String recitId) async =>
      (await call()).firstWhere((m) => m.recit.id == recitId);

  /// Marks the « Nouvelle médaille » of [recitId] as shown.
  Future<void> markSeen(String recitId) async {
    final settings = await _settings.settings();
    await _settings.save(
      settings.copyWith(medalsSeen: {...settings.medalsSeen, recitId}),
    );
  }

  Future<RecitMedal> _medal(
    Recit recit,
    Map<String, MancheResult> results,
    bool seen,
  ) async {
    final finished = [for (final id in recit.mancheIds) ?results[id]];
    final earned =
        recit.mancheIds.isNotEmpty && finished.length == recit.mancheIds.length;
    var alone = 0;
    for (final id in recit.mancheIds) {
      final last = await _progress.latestSession(QuizSessionKind.manche, id);
      if (last != null && last.isCompleted) alone += last.result?.alone ?? 0;
    }
    DateTime? earnedAt;
    if (earned) {
      for (final result in finished) {
        final at = result.firstCompletedAt;
        if (at != null && (earnedAt == null || at.isAfter(earnedAt))) {
          earnedAt = at;
        }
      }
    }
    return RecitMedal(
      recit: recit,
      state: earned
          ? MedalState.earned
          : finished.isNotEmpty
          ? MedalState.inProgress
          : MedalState.locked,
      finishedCount: finished.length,
      mancheCount: recit.mancheIds.length,
      earnedAt: earnedAt,
      stars: finished.fold(0, (sum, r) => sum + r.bestStars),
      foundAlone: alone,
      isNew: earned && !seen,
    );
  }
}
