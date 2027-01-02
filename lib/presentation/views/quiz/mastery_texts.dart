import '../../../domain/entities/quiz/mastery.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/mastery_usecases.dart';

// Texts of the mastery path that change with a count or with where the
// player is.

/// [one] or [many], as [QuizTexts.isSingular] says.
String countedText(
  QuizTexts texts,
  int n, {
  required QuizTextKey one,
  required QuizTextKey many,
  Map<String, Object> also = const {},
}) {
  final key = texts.isSingular(n) ? one : many;
  return texts.of(key, {if (key.variables.contains('n')) 'n': n, ...also});
}

/// « 12 versets confirmés sur 30 ».
String confirmedText(QuizTexts texts, int n, int total) => countedText(
  texts,
  n,
  one: QuizTextKeys.maitriseConfirmesUn,
  many: QuizTextKeys.maitriseConfirmes,
  also: {'total': total},
);

/// « 3 versets sus sur 7 ».
String learnedText(QuizTexts texts, int n, int total) => countedText(
  texts,
  n,
  one: QuizTextKeys.maitriseSusUn,
  many: QuizTextKeys.maitriseSus,
  also: {'total': total},
);

String toConfirmText(QuizTexts texts, int n) => countedText(
  texts,
  n,
  one: QuizTextKeys.maitriseAConfirmerUn,
  many: QuizTextKeys.maitriseAConfirmer,
);

String toCheckText(QuizTexts texts, int n) => countedText(
  texts,
  n,
  one: QuizTextKeys.maitriseAVerifierUn,
  many: QuizTextKeys.maitriseAVerifier,
);

/// « Il t'en reste 3 à confirmer, un autre jour… ».
String comeBackText(QuizTexts texts, int n) => countedText(
  texts,
  n,
  one: QuizTextKeys.maitriseDemainTexteUn,
  many: QuizTextKeys.maitriseDemainTexte,
);

/// « Encore 3 versets à confirmer pour gagner la médaille. », or what is
/// left when the [medal] was won before, in the other way.
String leftToConfirmText(QuizTexts texts, int n, {required bool medal}) =>
    medal && n == 0
    ? texts.of(QuizTextKeys.oreilleDeuxFacons)
    : countedText(
        texts,
        n,
        one: medal
            ? QuizTextKeys.oreilleResteUn
            : QuizTextKeys.maitriseFinResteUn,
        many: medal ? QuizTextKeys.oreilleReste : QuizTextKeys.maitriseFinReste,
      );

/// « 7 versets confirmés ! », at the end of a confirmation.
String justConfirmedText(QuizTexts texts, int n) => n == 0
    ? texts.of(QuizTextKeys.maitriseFinConfirmesZero)
    : countedText(
        texts,
        n,
        one: QuizTextKeys.maitriseFinConfirmesUn,
        many: QuizTextKeys.maitriseFinConfirmes,
      );

/// « 9 bonnes réponses sur 10. », at the end of a check.
String checkedText(QuizTexts texts, int n, int total) => countedText(
  texts,
  n,
  one: QuizTextKeys.maitriseFinVerifiesTexteUne,
  many: QuizTextKeys.maitriseFinVerifiesTexte,
  also: {'total': total},
);

/// « Versets 8 à 14 ».
String stepVersesText(QuizTexts texts, MasteryStep step) =>
    step.start == step.end
    ? texts.of(QuizTextKeys.maitriseEtapeVerset, {'n': step.start})
    : texts.of(QuizTextKeys.maitriseEtapeVersets, {
        'debut': step.start,
        'fin': step.end,
      });

/// The surah in progress on the quiz home: « Al-Mulk · 12 versets sus sur
/// 30 ».
String masteryTileText(QuizTexts texts, MasteryOverview surah) {
  final name = {'sourate': surah.name};
  return switch (surah.next) {
    MasteryNextKind.confirm => countedText(
      texts,
      surah.toConfirm,
      one: QuizTextKeys.maitriseTuileConfirmerUn,
      many: QuizTextKeys.maitriseTuileConfirmer,
      also: name,
    ),
    MasteryNextKind.check => countedText(
      texts,
      surah.toCheck,
      one: QuizTextKeys.maitriseTuileVerifierUn,
      many: QuizTextKeys.maitriseTuileVerifier,
      also: name,
    ),
    MasteryNextKind.comeBack => texts.of(
      QuizTextKeys.maitriseTuileDemain,
      name,
    ),
    MasteryNextKind.discover ||
    MasteryNextKind.practise ||
    MasteryNextKind.done => countedText(
      texts,
      surah.learned,
      one: QuizTextKeys.maitriseTuileSusUn,
      many: QuizTextKeys.maitriseTuileSus,
      also: {...name, 'total': surah.total},
    ),
  };
}
