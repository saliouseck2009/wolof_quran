import 'dart:math';

import 'package:quran/quran.dart' as quran;

import '../../entities/quiz/devine_catalog.dart';
import '../../entities/quiz/epreuve_catalog.dart';
import '../../entities/quiz/progress/knowledge_key.dart';
import '../../entities/quiz/progress/review_card.dart';
import '../../entities/quiz/quiz_texts.dart';
import '../../entities/quiz/quiz_verse.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';

/// Another excerpt of the same surah is preferred over the one last missed.
QuizItem? devineReviewItem(
  ReviewCard card,
  DevineCatalog catalog,
  QuizTexts texts,
  Random random,
) {
  final parts = card.key.value.split(':');
  if (parts.length != 3 || parts.first != 'devine') return null;
  final surah = int.tryParse(parts[1]);
  final listening = parts[2] == 'ecoute';
  if (surah == null || (!listening && parts[2] != 'lecture')) return null;
  final excerpts = catalog.excerpts
      .where(
        (item) =>
            item.surah == surah && (listening || isReadableDevineExcerpt(item)),
      )
      .toList();
  if (excerpts.isEmpty) return null;
  final alternatives = excerpts
      .where((item) => item.id != card.lastQuestionId)
      .toList();
  final pool = alternatives.isEmpty ? excerpts : alternatives;
  final excerpt = pool[random.nextInt(pool.length)];
  final choices = devineChoicesFor(excerpt, random);
  return QuizItem(
    questionId: excerpt.id,
    knowledgeKey: card.key,
    game: 'devine',
    reformulated:
        card.lastQuestionId != null && excerpt.id != card.lastQuestionId,
    question: texts.of(QuizTextKeys.questionDevineQuestion),
    choices: [
      for (final choice in choices)
        QuizChoice(
          text: '$choice · ${quran.getSurahName(choice)}',
          correct: choice == surah,
        ),
    ],
    explanation: excerpt.note,
    link: QuizVerseRange(
      surah: excerpt.surah,
      ayah: excerpt.startAyah,
      ayahEnd: excerpt.endAyah,
    ),
    hint: null,
    context: {'mode': parts[2]},
  );
}

/// The card key fixes the format; choices are reshuffled for revision.
QuizItem? epreuveReviewItem(
  ReviewCard card,
  EpreuveCatalog catalog,
  QuizTexts texts,
  Random random,
) {
  final parts = card.key.value.split(':');
  if (parts.length != 4 || parts.first != 'epreuve') return null;
  final surah = int.tryParse(parts[1]);
  final ayah = int.tryParse(parts[2]);
  if (surah == null || ayah == null) return null;
  final question = catalog.byKey(surah, ayah, parts[3]);
  if (question == null) return null;
  return epreuveItem(question, catalog, texts, random, key: card.key);
}

/// An `epreuve` question with its choices shuffled: format A shows the
/// Arabic verse and asks its translation, format B the reverse.
QuizItem epreuveItem(
  EpreuveReviewQuestion question,
  EpreuveCatalog catalog,
  QuizTexts texts,
  Random random, {
  KnowledgeKey? key,
  QuizVerseHint? hint,
}) {
  final surah = question.surah;
  final ayah = question.ayah;
  final formatA = question.format == 'A';
  final order = List<int>.generate(question.choices.length, (i) => i)
    ..shuffle(random);
  String verse(String reference) {
    final pair = reference.split(':');
    final s = int.parse(pair[0]);
    final v = int.parse(pair[1]);
    return formatA
        ? (catalog.frenchVerses[reference] ?? '')
        : quran.getVerse(s, v);
  }

  return QuizItem(
    questionId: question.id,
    knowledgeKey: key ?? KnowledgeKey.epreuve(surah, ayah, question.format),
    game: 'epreuve',
    reformulated: false,
    question: texts.of(
      formatA
          ? QuizTextKeys.epreuveTraductionQuestion
          : QuizTextKeys.epreuveVersetQuestion,
    ),
    choices: [
      for (final index in order)
        QuizChoice(
          text: verse(question.choices[index]),
          correct: index == question.correctIndex,
        ),
    ],
    explanation: catalog.frenchVerses['$surah:$ayah'] ?? '',
    link: QuizVerseRange(surah: surah, ayah: ayah, ayahEnd: ayah),
    hint: hint,
    context: {
      'format': question.format,
      // The verses shown, in the displayed order: seen from now on.
      'choice_refs': [
        for (final index in order) question.choices[index],
      ].join(','),
      'revision_lead': formatA
          ? quran.getVerse(surah, ayah)
          : catalog.frenchVerses['$surah:$ayah'] ?? '',
      'lead_is_arabic': '$formatA',
    },
  );
}
