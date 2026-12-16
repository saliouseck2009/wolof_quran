import '../../../domain/entities/quiz/quiz_texts.dart';

// Texts that change with a count: the pack has a key for one and a key
// for several (decision Q7 of the phase 2 brief).

/// « 1 manche · 6 questions », « 3 manches · 13 questions ».
String recitSummaryText(QuizTexts texts, int manches, int questions) =>
    manches == 1
    ? texts.of(QuizTextKeys.jeuxRecitResumeUne, {'n': questions})
    : texts.of(QuizTextKeys.jeuxRecitResume, {'m': manches, 'n': questions});

/// « 1 jour », « 14 jours ».
String daysText(QuizTexts texts, int days) => days == 1
    ? texts.of(QuizTextKeys.accueilJoursUn)
    : texts.of(QuizTextKeys.accueilJours, {'n': days});

/// « Jour validé · 15 jours » (right answer) or « Jour validé quand même
/// · 15 jours. » (mistake).
String dayValidatedText(QuizTexts texts, int days, {required bool anyway}) {
  if (anyway) {
    return days == 1
        ? texts.of(QuizTextKeys.questionQdjJourValideQuandMemeUn)
        : texts.of(QuizTextKeys.questionQdjJourValideQuandMeme, {'n': days});
  }
  return days == 1
      ? texts.of(QuizTextKeys.questionQdjJourValideUn)
      : texts.of(QuizTextKeys.questionQdjJourValide, {'n': days});
}
