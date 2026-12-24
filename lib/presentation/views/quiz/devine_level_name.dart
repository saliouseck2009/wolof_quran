import '../../../domain/entities/quiz/quiz_texts.dart';

/// The name of a level of « Devine la sourate » (`facile`), for a title.
String devineLevelName(QuizTexts texts, String level) => switch (level) {
  'facile' => texts.of(QuizTextKeys.audioStockageFacile),
  'moyen' => texts.of(QuizTextKeys.audioStockageMoyen),
  'difficile' => texts.of(QuizTextKeys.audioStockageDifficile),
  _ => level,
};

/// The same inside a sentence: « Vers le niveau moyen ».
String devineLevelInText(QuizTexts texts, String level) =>
    devineLevelName(texts, level).toLowerCase();
