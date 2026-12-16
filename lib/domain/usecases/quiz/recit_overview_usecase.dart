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
    return build(
      catalog,
      recit,
      await _progress.mancheResults(),
      await _resumePositions(_progress),
    );
  }

  /// The overview of [recit] from the round results and the 1-based
  /// question each round in progress resumes at.
  static RecitOverview build(
    RecitsCatalog catalog,
    Recit recit,
    Map<String, MancheResult> results,
    Map<String, int> resumeAt,
  ) {
    final manches = catalog.manchesOf(recit.id);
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
            resumeAt: resumeAt[manche.id],
          ),
      ],
    );
  }
}

/// Round id → 1-based question where its game in progress resumes.
Future<Map<String, int>> _resumePositions(
  QuizProgressRepository progress,
) async => {
  for (final session in await progress.inProgressSessions(
    QuizSessionKind.manche,
  ))
    session.ref: session.position + 1,
};

/// Every story with its progress (FunRecits).
class RecitsList extends Equatable {
  /// In the order of the prophets.
  final List<RecitOverview> recits;

  /// The story played last, while it has rounds left to finish; null
  /// before the first round or once that story is finished.
  final RecitOverview? inProgress;

  const RecitsList({required this.recits, required this.inProgress});

  int get stars => recits.fold(0, (sum, r) => sum + r.stars);

  int get maxStars => recits.fold(0, (sum, r) => sum + r.recit.maxStars);

  int get mancheCount => recits.fold(0, (sum, r) => sum + r.manches.length);

  @override
  List<Object?> get props => [recits, inProgress];
}

class LoadRecitsListUseCase {
  final RecitsRepository _recits;
  final QuizProgressRepository _progress;

  LoadRecitsListUseCase(this._recits, this._progress);

  Future<RecitsList> call() async {
    final catalog = await _recits.catalog();
    final results = await _progress.mancheResults();
    final resumeAt = await _resumePositions(_progress);
    final recits = [
      for (final recit in catalog.recits)
        LoadRecitOverviewUseCase.build(catalog, recit, results, resumeAt),
    ];
    final lastManche = await _progress.lastPlayedRef(QuizSessionKind.manche);
    RecitOverview? inProgress;
    if (lastManche != null) {
      for (final overview in recits) {
        if (overview.recit.mancheIds.contains(lastManche) &&
            overview.finishedCount < overview.manches.length) {
          inProgress = overview;
        }
      }
    }
    return RecitsList(recits: recits, inProgress: inProgress);
  }
}
