import '../../domain/entities/quiz/session/quiz_session.dart';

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

class CollectionGameArguments {
  /// Starts with the missing fact of this surah; a mixed training when
  /// null.
  final int? surah;

  const CollectionGameArguments({this.surah});
}

class MedalArguments {
  final String recitId;

  const MedalArguments(this.recitId);
}
