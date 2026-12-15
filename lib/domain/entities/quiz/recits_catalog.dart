import 'package:equatable/equatable.dart';

import 'quiz_verse.dart';

/// One prophet story of the quiz (« récit »), made of rounds.
class Recit extends Equatable {
  final String id;
  final int order;

  /// Latin name, such as `Musa`.
  final String character;

  /// Arabic name, such as `موسى`.
  final String nameAr;

  final List<String> mancheIds;
  final int questionCount;
  final int maxStars;
  final List<int> surahs;

  const Recit({
    required this.id,
    required this.order,
    required this.character,
    required this.nameAr,
    required this.mancheIds,
    required this.questionCount,
    required this.maxStars,
    required this.surahs,
  });

  @override
  List<Object?> get props => [
    id,
    order,
    character,
    nameAr,
    mancheIds,
    questionCount,
    maxStars,
    surahs,
  ];
}

/// A round of a story (« manche »), such as `m-musa-2`.
class Manche extends Equatable {
  final String id;
  final String character;

  /// 1-based position in its story.
  final int number;

  final String title;
  final String hook;
  final int questionCount;

  /// Verses the round covers, as written in the content (`20:24-36`).
  final String verses;

  const Manche({
    required this.id,
    required this.character,
    required this.number,
    required this.title,
    required this.hook,
    required this.questionCount,
    required this.verses,
  });

  @override
  List<Object?> get props => [
    id,
    character,
    number,
    title,
    hook,
    questionCount,
    verses,
  ];
}

class QuizChoice extends Equatable {
  final String text;
  final bool correct;

  const QuizChoice({required this.text, required this.correct});

  @override
  List<Object?> get props => [text, correct];
}

/// A question of a story. Two variants present the same fact (`factId`):
/// variant 1 is played in the round, variant 2 in the revision.
class RecitQuestion extends Equatable {
  final String id;
  final String factId;
  final int variant;
  final String character;

  /// Number of its round in the story.
  final int manche;

  final String mancheTitle;
  final int level;
  final String theme;
  final String question;

  /// In file order, not shuffled: the right answer is often first.
  final List<QuizChoice> choices;

  final String explanation;
  final QuizVerseRange link;

  /// Null when the question has no « Voir le verset » help.
  final QuizVerseHint? hint;

  const RecitQuestion({
    required this.id,
    required this.factId,
    required this.variant,
    required this.character,
    required this.manche,
    required this.mancheTitle,
    required this.level,
    required this.theme,
    required this.question,
    required this.choices,
    required this.explanation,
    required this.link,
    required this.hint,
  });

  int get correctIndex => choices.indexWhere((choice) => choice.correct);

  @override
  List<Object?> get props => [
    id,
    factId,
    variant,
    character,
    manche,
    mancheTitle,
    level,
    theme,
    question,
    choices,
    explanation,
    link,
    hint,
  ];
}

/// The `recits` pack in memory, withdrawals already removed: a withdrawn
/// question is never returned.
class RecitsCatalog {
  final String contentVersion;

  /// Sorted by [Recit.order].
  final List<Recit> recits;

  final List<Manche> manches;

  /// Usable questions, in file order.
  final List<RecitQuestion> questions;

  /// Questions in the pack before the withdrawals.
  final int packQuestionCount;

  final Map<String, String> _frenchVerses;
  final Map<String, Recit> _recitsById;
  final Map<String, Manche> _manchesById;
  final Map<String, RecitQuestion> _questionsById;

  RecitsCatalog({
    required this.contentVersion,
    required List<Recit> recits,
    required this.manches,
    required this.questions,
    required this.packQuestionCount,
    required Map<String, String> frenchVerses,
  }) : recits = List.unmodifiable(
         [...recits]..sort((a, b) => a.order.compareTo(b.order)),
       ),
       _frenchVerses = frenchVerses,
       _recitsById = {for (final recit in recits) recit.id: recit},
       _manchesById = {for (final manche in manches) manche.id: manche},
       _questionsById = {
         for (final question in questions) question.id: question,
       };

  Recit? recit(String id) => _recitsById[id];

  Manche? manche(String id) => _manchesById[id];

  /// A usable question by id; null when unknown or withdrawn.
  RecitQuestion? question(String id) => _questionsById[id];

  /// The rounds of a story, in its order.
  List<Manche> manchesOf(String recitId) => [
    for (final id in recit(recitId)?.mancheIds ?? const <String>[])
      ?_manchesById[id],
  ];

  /// The questions played in a round: the variant 1 questions of its
  /// character and number, in file order.
  List<RecitQuestion> roundQuestions(String mancheId) {
    final round = manche(mancheId);
    if (round == null) return const [];
    return [
      for (final question in questions)
        if (question.variant == 1 &&
            question.character == round.character &&
            question.manche == round.number)
          question,
    ];
  }

  /// The usable variants of a fact, by variant number.
  List<RecitQuestion> variantsOf(String factId) => [
    for (final question in questions)
      if (question.factId == factId) question,
  ]..sort((a, b) => a.variant.compareTo(b.variant));

  /// French text of a verse (Hamidullah, Quran.ai edition), or null when
  /// the pack does not carry it.
  String? frenchVerse(int surah, int ayah) => _frenchVerses['$surah:$ayah'];
}
