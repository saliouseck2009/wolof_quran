import 'package:equatable/equatable.dart';

import '../../entities/quiz/progress/round_rules.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/recits_repository.dart';

/// A round of a story as the player sees it.
class MancheOverview extends Equatable {
  final Manche manche;

  /// Best stars, or null when never finished.
  final int? bestStars;

  final bool unlocked;

  /// 1-based question to resume at, when a game is in progress.
  final int? resumeAt;

  const MancheOverview({
    required this.manche,
    required this.bestStars,
    required this.unlocked,
    required this.resumeAt,
  });

  bool get finished => bestStars != null;

  @override
  List<Object?> get props => [manche, bestStars, unlocked, resumeAt];
}

/// A story with the progress of its rounds (FunRecitNew, FunRecit).
class RecitOverview extends Equatable {
  final Recit recit;
  final List<MancheOverview> manches;

  const RecitOverview({required this.recit, required this.manches});

  int get finishedCount => manches.where((m) => m.finished).length;

  int get stars => manches.fold<int>(0, (sum, m) => sum + (m.bestStars ?? 0));

  /// Never played: no finished round and no game in progress.
  bool get notStarted =>
      finishedCount == 0 && manches.every((m) => m.resumeAt == null);

  /// The round to play next: a game in progress, else the first unlocked
  /// round not finished, else the first round.
  MancheOverview get next =>
      manches.where((m) => m.resumeAt != null).firstOrNull ??
      manches.where((m) => m.unlocked && !m.finished).firstOrNull ??
      manches.first;

  @override
  List<Object?> get props => [recit, manches];
}

class LoadRecitOverviewUseCase {
  final RecitsRepository _recits;
  final QuizProgressRepository _progress;

  LoadRecitOverviewUseCase(this._recits, this._progress);

  Future<RecitOverview> call(String recitId) async {
    final catalog = await _recits.catalog();
    final recit = catalog.recit(recitId);
    if (recit == null) throw StateError('Unknown story $recitId');
    final results = await _progress.mancheResults();
    final manches = catalog.manchesOf(recitId);
    final finishedNumbers = {
      for (final m in manches)
        if (results.containsKey(m.id)) m.number,
    };
    return RecitOverview(
      recit: recit,
      manches: [
        for (final manche in manches)
          MancheOverview(
            manche: manche,
            bestStars: results[manche.id]?.bestStars,
            unlocked: RoundRules.isUnlocked(manche.number, finishedNumbers),
            resumeAt: await _resumeAt(manche.id),
          ),
      ],
    );
  }

  Future<int?> _resumeAt(String mancheId) async {
    final session = await _progress.inProgress(
      QuizSessionKind.manche,
      mancheId,
    );
    return session == null ? null : session.position + 1;
  }
}
