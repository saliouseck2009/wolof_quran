import '../../domain/entities/quiz/mastery.dart';
import '../../domain/entities/quiz/memorisation.dart';
import '../../domain/entities/quiz/session/quiz_session.dart';
import '../../domain/usecases/quiz/challenge_usecases.dart';
import '../../domain/usecases/quiz/numbers_usecases.dart';
import '../../domain/usecases/quiz/question_pool.dart';

class RecitArguments {
  final String recitId;

  const RecitArguments(this.recitId);
}

class MancheArguments {
  final String mancheId;

  const MancheArguments(this.mancheId);
}

class MancheBilanArguments {
  /// The finished game.
  final QuizSession session;

  const MancheBilanArguments(this.session);
}

class RevisionEndArguments {
  /// The finished revision.
  final QuizSession session;

  const RevisionEndArguments(this.session);
}

class QuickRoundArguments {
  /// Questions of this story only; every story when null.
  final String? recitId;

  /// Left out of the draw (the question of the day).
  final String? excludeQuestionId;

  const QuickRoundArguments({this.recitId, this.excludeQuestionId});
}

class QuickRoundEndArguments {
  final QuizSession session;

  const QuickRoundEndArguments(this.session);
}

class QuizEntryArguments {
  /// A screen to open over the quiz home once the content is ready (the
  /// question of the day, from its notification).
  final String? openAfter;

  const QuizEntryArguments({this.openAfter});
}

class SurahCardArguments {
  final int surah;

  const SurahCardArguments(this.surah);
}

class MasteryStepArguments {
  final MasteryStep step;
  final MasteryWay way;

  const MasteryStepArguments(this.step, [this.way = MasteryWay.reading]);
}

/// A game of the mastery path: a step to learn, or the verses of a surah to
/// confirm or to check.
class MasteryGameArguments {
  final MasteryStage stage;
  final int surah;
  final MasteryWay way;

  /// The step to learn; null for the other two.
  final MasteryStep? step;

  MasteryGameArguments.practice(
    MasteryStep this.step, [
    this.way = MasteryWay.reading,
  ]) : stage = MasteryStage.practice,
       surah = step.surah;

  const MasteryGameArguments.confirmation(
    this.surah, [
    this.way = MasteryWay.reading,
  ]) : stage = MasteryStage.confirmation,
       step = null;

  const MasteryGameArguments.upkeep(this.surah, [this.way = MasteryWay.reading])
    : stage = MasteryStage.upkeep,
      step = null;
}

class MasteryEndArguments {
  /// The finished game.
  final QuizSession session;

  const MasteryEndArguments(this.session);
}

/// Surahs to learn together with their numbers.
class NumberGroupArguments {
  final NumberGroup group;

  const NumberGroupArguments(this.group);
}

/// A game about the numbers of the surahs: a group to learn, or every
/// number to confirm or to check today.
class NumbersGameArguments {
  final MasteryStage stage;

  /// The group to learn; null for the other two.
  final NumberGroup? group;

  const NumbersGameArguments.practice(NumberGroup this.group)
    : stage = MasteryStage.practice;

  const NumbersGameArguments.confirmation()
    : stage = MasteryStage.confirmation,
      group = null;

  const NumbersGameArguments.upkeep()
    : stage = MasteryStage.upkeep,
      group = null;
}

class NumbersEndArguments {
  /// The finished game.
  final QuizSession session;

  const NumbersEndArguments(this.session);
}

class MemorisationGameArguments {
  /// The zone of a new game; the game in progress when null.
  final MemoZone? zone;
  final int count;
  final bool traps;

  const MemorisationGameArguments({
    required MemoZone this.zone,
    required this.count,
    required this.traps,
  });

  const MemorisationGameArguments.resume()
    : zone = null,
      count = 0,
      traps = false;
}

class MemorisationEndArguments {
  /// The finished game.
  final QuizSession session;

  const MemorisationEndArguments(this.session);
}

class ChallengeGameArguments {
  final ChallengeMode mode;
  final QuestionTheme theme;
  final bool timer;

  const ChallengeGameArguments({
    required this.mode,
    required this.theme,
    required this.timer,
  });
}

class ChallengeEndArguments {
  /// The finished game.
  final QuizSession session;

  const ChallengeEndArguments(this.session);
}

class DuelGameArguments {
  /// Players one and two; empty when not given.
  final (String, String) names;
  final int count;
  final QuestionTheme theme;

  const DuelGameArguments({
    required this.names,
    required this.count,
    required this.theme,
  });
}

class CollectionGameArguments {
  /// Starts with the missing fact of this surah; a mixed training when
  /// null.
  final int? surah;

  const CollectionGameArguments({this.surah});
}

class MedalArguments {
  /// A story, `sourate-67` for a surah medal, or [prayerId].
  final String recitId;

  const MedalArguments(this.recitId);

  MedalArguments.surah(int surah) : recitId = 'sourate-$surah';

  /// « Comprendre ma prière », once its surahs are all won.
  const MedalArguments.prayer() : recitId = prayerId;

  static const String prayerId = 'ma-priere';
}

/// « Mes médailles », with the medals of the surahs first from the
/// collection.
class MedalsArguments {
  final bool surahsFirst;

  const MedalsArguments({this.surahsFirst = false});
}
