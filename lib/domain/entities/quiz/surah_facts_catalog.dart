import 'package:equatable/equatable.dart';

import 'progress/knowledge_key.dart';
import 'quiz_verse.dart';
import 'recits_catalog.dart';

/// What the player finds about a surah.
enum SurahFactKind {
  /// « Quel est le numéro de la sourate Al-Mulk ? »
  number,

  /// « Quelle est la sourate numéro 67 ? »
  name,

  /// « Que signifie Al-Mulk ? », for the 63 names with a clear meaning.
  meaning;

  /// The knowledge of this fact for [surah]. The number and the name come
  /// from the same `num-NNN` of the content but are two things to know.
  KnowledgeKey key(int surah) {
    final id = surah.toString().padLeft(3, '0');
    return KnowledgeKey.sourate(switch (this) {
      number => 'num-$id:numero',
      name => 'num-$id:nom',
      meaning => 'sens-$id',
    });
  }
}

class SurahQuestion extends Equatable {
  final String id;
  final int surah;
  final SurahFactKind kind;
  final String question;
  final List<QuizChoice> choices;
  final String explanation;
  final QuizVerseRange link;

  /// The question names the surah, so its name can be shown with it. False
  /// when the name is what is asked.
  final bool namesSurah;

  /// 1 or 2 (`niveau`).
  final int level;

  const SurahQuestion({
    required this.id,
    required this.surah,
    required this.kind,
    required this.question,
    required this.choices,
    required this.explanation,
    required this.link,
    required this.namesSurah,
    this.level = 1,
  });

  @override
  List<Object?> get props => [id, surah, kind, question, choices];
}

/// A question about the Quran as a whole (« Combien de sourates compte le
/// Coran ? »). Asked in the challenge and the duel, never in the
/// collection. Only its first wording is kept: the second one often asks
/// something else.
class GeneralSurahFact extends Equatable {
  final String id;

  /// `sourates-basmala`.
  final String factId;
  final String question;
  final List<QuizChoice> choices;
  final String explanation;
  final QuizVerseRange link;
  final int level;

  const GeneralSurahFact({
    required this.id,
    required this.factId,
    required this.question,
    required this.choices,
    required this.explanation,
    required this.link,
    required this.level,
  });

  KnowledgeKey get key => KnowledgeKey.sourate(factId);

  @override
  List<Object?> get props => [id, factId, question, choices];
}

/// The `num-` and `sens-` questions of the `sourates` pack, withdrawals
/// removed. Its [general] questions are not part of the collection.
class SurahFactsCatalog {
  final String contentVersion;

  /// Name of each surah as the questions write it (« Al-Mulk »).
  final Map<int, String> names;

  /// Meaning of the names that have one (« La royauté »).
  final Map<int, String> meanings;

  final Map<int, Map<SurahFactKind, List<SurahQuestion>>> _questions;

  /// Those that ask what no fact of a surah already asks.
  final List<GeneralSurahFact> general;

  const SurahFactsCatalog({
    required this.contentVersion,
    required this.names,
    required this.meanings,
    this.general = const [],
    required Map<int, Map<SurahFactKind, List<SurahQuestion>>> questions,
  }) : _questions = questions;

  static const int surahCount = 114;

  /// The facts to find for [surah]: two or three.
  List<SurahFactKind> kindsOf(int surah) => [
    for (final kind in SurahFactKind.values)
      if (questionsOf(surah, kind).isNotEmpty) kind,
  ];

  List<SurahQuestion> questionsOf(int surah, SurahFactKind kind) =>
      _questions[surah]?[kind] ?? const [];
}
