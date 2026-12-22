import 'dart:math';

import '../../entities/quiz/progress/knowledge_key.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../entities/quiz/surah_facts_catalog.dart';
import 'collection_usecases.dart';
import 'quiz_game_usecases.dart';

/// What the questions of a challenge or a duel are about.
enum QuestionTheme {
  mixed('tout'),
  stories('recits'),
  surahs('sourates');

  final String id;

  const QuestionTheme(this.id);

  static QuestionTheme fromId(String? id) =>
      values.firstWhere((theme) => theme.id == id, orElse: () => mixed);
}

/// One thing to know, and how to ask it.
class PoolQuestion {
  final KnowledgeKey key;

  /// [QuestionTheme.stories] or [QuestionTheme.surahs].
  final QuestionTheme theme;

  /// What a surah question asks; null for a story and a general question.
  final SurahFactKind? fact;

  /// The surah a question is about; null for a story and a general question.
  final int? surah;
  final int level;

  /// The question as frozen in a game, its answers shuffled.
  final QuizItem Function(Random random) build;

  const PoolQuestion({
    required this.key,
    required this.theme,
    this.fact,
    this.surah,
    required this.level,
    required this.build,
  });
}

/// The questions shared by the challenge and the duel: the stories, the
/// facts of the surahs and the general questions, each thing to know once.
class QuestionPool {
  final List<PoolQuestion> questions;

  const QuestionPool(this.questions);

  factory QuestionPool.of(RecitsCatalog recits, SurahFactsCatalog surahs) {
    // Several facts may share a first wording: one is enough.
    final stories = <String, RecitQuestion>{
      for (final question in recits.questions)
        if (question.variant == 1) question.factId: question,
    };
    return QuestionPool([
      for (final question in stories.values)
        PoolQuestion(
          key: KnowledgeKey.recit(question.factId),
          theme: QuestionTheme.stories,
          level: question.level,
          build: (random) {
            final manche = mancheOf(recits, question);
            return recitItem(
              question,
              random: random,
              recitId: manche == null ? '' : recitIdOf(recits, manche.id),
              mancheId: manche?.id ?? '',
            );
          },
        ),
      for (var surah = 1; surah <= SurahFactsCatalog.surahCount; surah++)
        for (final kind in surahs.kindsOf(surah))
          PoolQuestion(
            key: kind.key(surah),
            theme: QuestionTheme.surahs,
            fact: kind,
            surah: surah,
            level: surahs.questionsOf(surah, kind).first.level,
            build: (random) {
              final wordings = surahs.questionsOf(surah, kind);
              return surahItem(
                wordings[random.nextInt(wordings.length)],
                random: random,
              );
            },
          ),
      for (final fact in surahs.general)
        PoolQuestion(
          key: fact.key,
          theme: QuestionTheme.surahs,
          level: fact.level,
          build: (random) => generalSurahItem(fact, random: random),
        ),
    ]);
  }

  /// Up to [count] questions of [theme], none of [exclude]. The first
  /// [easyFirst] are of level 1 while there are some. The questions of
  /// [last] (the game before) come after all the others. A mixed draw
  /// alternates stories and surahs.
  List<PoolQuestion> draw({
    required QuestionTheme theme,
    required int count,
    required Random random,
    int easyFirst = 0,
    Set<KnowledgeKey> exclude = const {},
    Set<KnowledgeKey> last = const {},
  }) {
    List<PoolQuestion> deck(QuestionTheme of) {
      final shuffled = [
        for (final question in questions)
          if (question.theme == of && !exclude.contains(question.key)) question,
      ]..shuffle(random);
      return [
        ...shuffled.where((q) => !last.contains(q.key)),
        ...shuffled.where((q) => last.contains(q.key)),
      ];
    }

    final decks = [
      if (theme != QuestionTheme.surahs) deck(QuestionTheme.stories),
      if (theme != QuestionTheme.stories) deck(QuestionTheme.surahs),
    ]..shuffle(random);
    final drawn = <PoolQuestion>[];
    for (var turn = 0; drawn.length < count; turn++) {
      final filled = decks.where((d) => d.isNotEmpty).toList();
      if (filled.isEmpty) break;
      final own = decks[turn % decks.length];
      final from = own.isEmpty ? filled.first : own;
      final easy = drawn.length < easyFirst
          ? from.indexWhere((q) => q.level == 1)
          : 0;
      drawn.add(from.removeAt(easy < 0 ? 0 : easy));
    }
    return drawn;
  }
}
