import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/collection_usecases.dart';
import '../../../domain/usecases/quiz/mastery_usecases.dart';
import '../../../domain/usecases/quiz/numbers_usecases.dart';
import 'mastery_texts.dart';
import 'medal_pages.dart';

// Texts about the numbers of the surahs that change with a count or with
// where the player is.

Map<String, Object> _bounds(NumberGroup group) => {
  'debut': group.start,
  'fin': group.end,
};

/// « Sourates 1 à 6 ».
String numberGroupText(QuizTexts texts, NumberGroup group) =>
    texts.of(QuizTextKeys.numerosGroupe, _bounds(group));

/// « Sourates 1 à 6 apprises ! ».
String numberGroupLearnedText(QuizTexts texts, NumberGroup group) =>
    texts.of(QuizTextKeys.numerosFinGroupeTitre, _bounds(group));

/// « 3 numéros sus sur 6 ».
String numbersLearnedText(QuizTexts texts, int n, int total) => countedText(
  texts,
  n,
  one: QuizTextKeys.numerosSusUn,
  many: QuizTextKeys.numerosSus,
  also: {'total': total},
);

String numbersToConfirmText(QuizTexts texts, int n) => countedText(
  texts,
  n,
  one: QuizTextKeys.numerosAConfirmerUn,
  many: QuizTextKeys.numerosAConfirmer,
);

String numbersToCheckText(QuizTexts texts, int n) => countedText(
  texts,
  n,
  one: QuizTextKeys.numerosAVerifierUn,
  many: QuizTextKeys.numerosAVerifier,
);

/// « Il te reste 6 numéros à confirmer, un autre jour… ».
String numbersComeBackText(QuizTexts texts, int n) => countedText(
  texts,
  n,
  one: QuizTextKeys.numerosDemainTexteUn,
  many: QuizTextKeys.numerosDemainTexte,
);

/// « 6 sourates de plus ! », at the end of a confirmation.
String surahsWonText(QuizTexts texts, int n) => n == 0
    ? texts.of(QuizTextKeys.maitriseFinConfirmesZero)
    : countedText(
        texts,
        n,
        one: QuizTextKeys.numerosFinConfirmesUn,
        many: QuizTextKeys.numerosFinConfirmes,
      );

/// « Ta collection : 12 sourates sur 114. ».
String collectionCountText(QuizTexts texts, SurahCollection collection) =>
    countedText(
      texts,
      collection.completedCount,
      one: QuizTextKeys.numerosFinCompteUn,
      many: QuizTextKeys.numerosFinCompte,
      also: {'total': collection.total},
    );

/// The button of what comes next; null when nothing waits today.
String? numbersNextLabel(QuizTexts texts, SurahCollection collection) {
  final open = collection.openGroup;
  return switch (collection.next) {
    MasteryNextKind.confirm => texts.of(QuizTextKeys.numerosBoutonConfirmer),
    MasteryNextKind.check => texts.of(QuizTextKeys.numerosBoutonVerifier),
    MasteryNextKind.discover => texts.of(
      QuizTextKeys.numerosBoutonApprendre,
      _bounds(open!.group),
    ),
    MasteryNextKind.practise => texts.of(
      open!.inProgress
          ? QuizTextKeys.numerosBoutonReprendre
          : QuizTextKeys.numerosBoutonExercer,
      _bounds(open.group),
    ),
    MasteryNextKind.comeBack || MasteryNextKind.done => null,
  };
}

/// What is known of the number of [surah], on its card.
String numberStateText(QuizTexts texts, CollectedSurah surah) =>
    switch (surah.number) {
      final number when number.needsRefresh => texts.of(
        QuizTextKeys.maitriseRafraichir,
      ),
      final number when number.isConfirmed => texts.of(
        QuizTextKeys.numerosFicheSu,
        {'date': medalDate(number.confirmedOn!.toDateTime(), texts)},
      ),
      final number when number.isLearned => texts.of(
        QuizTextKeys.numerosFicheAConfirmer,
      ),
      _ when surah.shown => texts.of(QuizTextKeys.numerosFicheEnCours),
      _ => texts.of(QuizTextKeys.collectionSavoirADecouvrir),
    };

/// « Complétée », « En cours », « À découvrir ».
String surahStateText(QuizTexts texts, SurahCollectionState state) => texts.of(
  switch (state) {
    SurahCollectionState.completed => QuizTextKeys.collectionLegendeCompletee,
    SurahCollectionState.inProgress => QuizTextKeys.collectionFiltreEnCours,
    SurahCollectionState.toDiscover => QuizTextKeys.collectionFiltreADecouvrir,
  },
);
