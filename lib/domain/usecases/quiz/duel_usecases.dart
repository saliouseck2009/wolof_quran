import 'dart:math';

import '../../../core/quiz/quiz_clock.dart';
import '../../entities/quiz/devine_catalog.dart';
import '../../entities/quiz/duel_match.dart';
import '../../entities/quiz/progress/knowledge_key.dart';
import '../../entities/quiz/quiz_text_keys.dart';
import '../../entities/quiz/quiz_verse.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../entities/quiz/surah_facts_catalog.dart';
import '../../repositories/quiz/devine_repository.dart';
import '../../repositories/quiz/duel_repository.dart';
import '../../repositories/quiz/quiz_texts_repository.dart';
import '../../repositories/quiz/recits_repository.dart';
import '../../repositories/quiz/surah_facts_repository.dart';
import 'question_pool.dart';

/// Draws the questions of a duel. They are not a game of the quiz: nothing
/// is saved.
///
/// The families take turns, whatever their size: the number of a surah, the
/// meaning of its name (with the few general questions), the surah of a
/// verse, and the stories. A surah is asked about once while others are
/// left: one question must not give the answer to another.
class DrawDuelUseCase {
  /// Characters of a question with its answers that fit half a screen.
  static const int longestQuestion = 200;

  /// Arabic letters and spaces of a verse, without its marks.
  static const int longestVerse = 100;

  final RecitsRepository _recits;
  final SurahFactsRepository _facts;
  final DevineRepository _devine;
  final QuizTextsRepository _texts;
  final Random _random;

  DrawDuelUseCase(
    this._recits,
    this._facts,
    this._devine,
    this._texts, {
    Random? random,
  }) : _random = random ?? Random();

  /// [count] questions of [theme]; those already [seen] come last.
  Future<List<QuizItem>> call({
    required QuestionTheme theme,
    required int count,
    Set<KnowledgeKey> seen = const {},
  }) async {
    final facts =
        await _facts.catalog() ?? (throw StateError('No sourates pack'));
    final pool = QuestionPool.of(await _recits.catalog(), facts).questions;
    const numbers = {SurahFactKind.number, SurahFactKind.name};
    final surahs = pool.where((q) => q.theme == QuestionTheme.surahs);
    final decks = [
      if (theme != QuestionTheme.surahs)
        _deck(pool.where((q) => q.theme == QuestionTheme.stories), seen),
      if (theme != QuestionTheme.stories) ...[
        _deck(surahs.where((q) => numbers.contains(q.fact)), seen),
        _deck(surahs.where((q) => !numbers.contains(q.fact)), seen),
        _deck(await _verses(facts), seen),
      ],
    ]..shuffle(_random);

    final items = <QuizItem>[];
    final asked = <int>{};
    while (items.length < count && decks.isNotEmpty) {
      final deck = decks.removeAt(0);
      while (deck.isNotEmpty) {
        final other = deck.indexWhere((q) => !asked.contains(q.surah));
        final question = deck.removeAt(max(other, 0));
        final item = question.build(_random);
        if (_length(item) > longestQuestion) continue;
        items.add(item);
        if (question.surah case final surah?) asked.add(surah);
        break;
      }
      if (deck.isNotEmpty) decks.add(deck);
    }
    return items;
  }

  List<PoolQuestion> _deck(
    Iterable<PoolQuestion> questions,
    Set<KnowledgeKey> seen,
  ) {
    final shuffled = questions.toList()..shuffle(_random);
    return [
      ...shuffled.where((q) => !seen.contains(q.key)),
      ...shuffled.where((q) => seen.contains(q.key)),
    ];
  }

  /// « De quelle sourate vient cet extrait ? », once per surah, from the
  /// short excerpts of Devine that are not the hardest.
  Future<List<PoolQuestion>> _verses(SurahFactsCatalog facts) async {
    final question = (await _texts.texts()).of(
      QuizTextKeys.questionDevineQuestion,
    );
    final bySurah = <int, List<DevineExcerpt>>{};
    for (final excerpt in (await _devine.catalog()).excerpts) {
      if (excerpt.level != devineLevels.last &&
          isReadableDevineExcerpt(excerpt) &&
          normalizeArabic(devineExcerptText(excerpt)).length <= longestVerse) {
        bySurah.putIfAbsent(excerpt.surah, () => []).add(excerpt);
      }
    }
    return [
      for (final MapEntry(key: surah, value: excerpts) in bySurah.entries)
        PoolQuestion(
          key: KnowledgeKey.devine(surah, listening: false),
          theme: QuestionTheme.surahs,
          surah: surah,
          level: 1,
          build: (random) {
            final excerpt = excerpts[random.nextInt(excerpts.length)];
            return QuizItem(
              questionId: excerpt.id,
              knowledgeKey: KnowledgeKey.devine(surah, listening: false),
              game: 'devine',
              reformulated: false,
              question: question,
              choices: [
                for (final choice in devineChoicesFor(excerpt, random))
                  QuizChoice(
                    text: facts.names[choice]!,
                    correct: choice == surah,
                  ),
              ],
              explanation: excerpt.note,
              link: QuizVerseRange(
                surah: surah,
                ayah: excerpt.startAyah,
                ayahEnd: excerpt.endAyah,
              ),
              hint: null,
            );
          },
        ),
    ];
  }

  static int _length(QuizItem item) => item.choices.fold(
    item.question.length,
    (sum, choice) => sum + choice.text.length,
  );
}

/// Keeps a finished duel: the day counts, nothing else of the progress
/// changes.
class SaveDuelUseCase {
  final DuelRepository _duels;
  final QuizClock _clock;

  SaveDuelUseCase(this._duels, this._clock);

  Future<void> call({
    required String id,
    required QuestionTheme theme,
    required DuelMatch match,
  }) async {
    if (match.phase != DuelPhase.finished) {
      throw StateError('Only a finished duel is kept');
    }
    await _duels.save(
      DuelRecord(
        id: id,
        playedAt: _clock.nowUtc(),
        localDate: _clock.today(),
        theme: theme.id,
        questionCount: match.items.length,
        scores: (match.score(DuelPlayer.one), match.score(DuelPlayer.two)),
        correct: (match.correct(DuelPlayer.one), match.correct(DuelPlayer.two)),
      ),
    );
  }
}
