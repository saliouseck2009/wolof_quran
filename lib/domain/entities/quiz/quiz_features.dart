import 'quiz_rules.dart';

/// A game or page of the quiz, named as in the `jeux` section of the
/// `regles` pack.
enum QuizFeature {
  dailyQuestion('question_du_jour', {'recits'}),
  recits('recits', {'recits'}),
  quickRound('manche_rapide', {'recits'}),
  revision('revision', {'recits'}),
  afterListening('apres_ecoute', {'epreuve'}),
  guessSurah('devine', {'devine', 'audio'}),
  reminders('rappels', {'rappels', 'invocations'}),
  invocations('invocations', {'invocations'}),
  collection('collection', {'sourates'}),
  mastery('maitrise', {'epreuve', 'sourates'}),

  /// The same path by ear, in Wolof: inside the pages of [mastery].
  masteryByEar('oreille', {'epreuve', 'sourates'}),
  prayerGoal('ma_priere', {'epreuve', 'sourates'}),
  memorisation('memorisation', {'memorisation', 'audio', 'sourates'}),
  challenge('defi', {'recits', 'sourates'}),
  duel('duel', {'recits', 'sourates', 'devine'});

  /// Key of the game in `regles.jeux`.
  final String rulesId;

  /// Content packs the game reads.
  final Set<String> packIds;

  const QuizFeature(this.rulesId, this.packIds);
}

/// Which features the user sees.
///
/// A feature shows when this build implements it ([capabilities]) and the
/// `regles` pack switches it on with an open wave. The remote rules can
/// therefore never show a game the app does not know how to play.
class QuizFeatures {
  /// Features this build of the app implements.
  static const Set<QuizFeature> appCapabilities = {
    QuizFeature.dailyQuestion,
    QuizFeature.recits,
    QuizFeature.quickRound,
    QuizFeature.revision,
    QuizFeature.afterListening,
    QuizFeature.guessSurah,
    QuizFeature.collection,
    QuizFeature.mastery,
    QuizFeature.masteryByEar,
    QuizFeature.prayerGoal,
    QuizFeature.memorisation,
    QuizFeature.challenge,
    QuizFeature.duel,
    QuizFeature.reminders,
    QuizFeature.invocations,
  };

  /// Packs every build needs, whatever the features.
  static const Set<String> basePackIds = {'regles', 'textes'};

  final QuizRules rules;
  final Set<QuizFeature> capabilities;

  const QuizFeatures(this.rules, {this.capabilities = appCapabilities});

  bool isAvailable(QuizFeature feature) =>
      capabilities.contains(feature) && rules.isGameEnabled(feature.rulesId);

  Set<QuizFeature> get available => {
    for (final feature in capabilities)
      if (isAvailable(feature)) feature,
  };

  /// Packs to install: the base packs and those of every implemented
  /// feature. Chosen from the capabilities only, so the list is known
  /// before the `regles` pack is installed, and switching a game on
  /// remotely finds its content already there.
  static List<String> requiredPackIds({
    Set<QuizFeature> capabilities = appCapabilities,
  }) => [
    ...basePackIds,
    for (final id in {for (final f in capabilities) ...f.packIds})
      if (!basePackIds.contains(id)) id,
  ];
}
