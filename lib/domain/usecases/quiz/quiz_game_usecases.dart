import 'dart:developer';
import 'dart:math' show Random;

import 'package:flutter/foundation.dart' show protected;
import 'package:uuid/uuid.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../../core/reading/local_date.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/progress/knowledge_key.dart';
import '../../entities/quiz/progress/progress_rules.dart';
import '../../entities/quiz/progress/review_card.dart';
import '../../entities/quiz/progress/round_rules.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/quiz_texts_repository.dart';
import '../../repositories/quiz/devine_repository.dart';
import '../../repositories/quiz/epreuve_repository.dart';
import '../../repositories/quiz/surah_facts_repository.dart';
import '../../repositories/quiz/memorisation_repository.dart';
import 'collection_usecases.dart';
import 'memorisation_usecases.dart';
import '../../repositories/quiz/recits_repository.dart';
import 'quiz_review_variants.dart';

/// Builds the frozen snapshot of a story question, choices shuffled.
QuizItem recitItem(
  RecitQuestion question, {
  required Random random,
  required String recitId,
  required String mancheId,
  bool reformulated = false,
}) {
  final order = RoundRules.shuffledOrder(question.choices.length, random);
  return QuizItem(
    questionId: question.id,
    knowledgeKey: KnowledgeKey.recit(question.factId),
    game: 'recits',
    reformulated: reformulated,
    question: question.question,
    choices: [for (final i in order) question.choices[i]],
    explanation: question.explanation,
    link: question.link,
    hint: question.hint,
    context: {'recit_id': recitId, 'manche_id': mancheId},
  );
}

/// The story and round ids of a round id (`m-musa-2` → musa).
String recitIdOf(RecitsCatalog catalog, String mancheId) {
  for (final recit in catalog.recits) {
    if (recit.mancheIds.contains(mancheId)) return recit.id;
  }
  return '';
}

/// The round a question belongs to (its character and round number).
Manche? mancheOf(RecitsCatalog catalog, RecitQuestion question) {
  for (final manche in catalog.manches) {
    if (manche.character == question.character &&
        manche.number == question.manche) {
      return manche;
    }
  }
  return null;
}

/// Takes out of a game in progress the items whose question is no longer
/// usable (withdrawn since the game started). Returns the game as it is
/// now: possibly finished when nothing is left to play.
Future<QuizSession> dropWithdrawnItems(
  QuizSession session,
  RecitsCatalog catalog,
  QuizProgressRepository progress,
) async {
  final withdrawn = {
    for (var i = 0; i < session.items.length; i++)
      if (session.items[i].game == 'recits' &&
          catalog.question(session.items[i].questionId) == null)
        i,
  };
  if (withdrawn.isEmpty) return session;
  log(
    'Quiz: ${withdrawn.length} withdrawn question(s) taken out of '
    'game ${session.id}',
  );
  return await progress.removeItems(session.id, withdrawn) ?? session;
}

/// The review cards due on [today] that can still be shown. A card of a
/// story fact with no usable variant left (every presentation withdrawn)
/// is deleted.
Future<List<ReviewCard>> playableDueCards(
  QuizProgressRepository progress,
  RecitsCatalog catalog,
  LocalDate today, {
  int? limit,
}) async {
  final due = await progress.dueCards(today, limit: limit);
  final unplayable = [
    for (final card in due)
      if (card.key.value.startsWith('recit:') &&
          RevisionVariant.select(
                catalog.variantsOf(card.key.value.substring('recit:'.length)),
              ) ==
              null)
        card.key,
  ];
  if (unplayable.isEmpty) return due;
  log('Quiz: ${unplayable.length} card(s) without question deleted');
  await progress.deleteCards(unplayable);
  return progress.dueCards(today, limit: limit);
}

/// Resumes the game in progress of a round, or starts a new one: questions
/// in file order, choices shuffled once and frozen, rules frozen.
class StartMancheUseCase {
  final RecitsRepository _recits;
  final QuizRulesRepository _rules;
  final QuizProgressRepository _progress;
  final QuizClock _clock;
  final Random _random;
  final Uuid _uuid;

  StartMancheUseCase(
    this._recits,
    this._rules,
    this._progress,
    this._clock, {
    Random? random,
    Uuid uuid = const Uuid(),
  }) : _random = random ?? Random(),
       _uuid = uuid;

  Future<QuizSession> call(String mancheId) async {
    final existing = await _progress.inProgress(
      QuizSessionKind.manche,
      mancheId,
    );
    final catalog = await _recits.catalog();
    if (existing != null) {
      return dropWithdrawnItems(existing, catalog, _progress);
    }

    final questions = catalog.roundQuestions(mancheId);
    if (questions.isEmpty) {
      throw StateError('Round $mancheId has no question');
    }
    final recitId = recitIdOf(catalog, mancheId);
    final now = _clock.nowUtc();
    return _progress.createSession(
      QuizSession(
        id: _uuid.v4(),
        kind: QuizSessionKind.manche,
        ref: mancheId,
        contentVersion: catalog.contentVersion,
        rules: ProgressRules.from(await _rules.rules()),
        params: QuizGameParams.manche,
        items: [
          for (final question in questions)
            recitItem(
              question,
              random: _random,
              recitId: recitId,
              mancheId: mancheId,
            ),
        ],
        queue: [for (var i = 0; i < questions.length; i++) QueueEntry(i)],
        position: 0,
        streak: 0,
        pendingHelp: HelpUsage.none,
        status: QuizSessionStatus.inProgress,
        result: null,
        answers: const [],
        createdAt: now,
        updatedAt: now,
      ),
    );
  }
}

/// Resumes the revision in progress, or starts one with every card due
/// today (at most [maxCards]). Returns null when nothing is due.
class StartRevisionUseCase {
  /// Temporary cap of the prototype.
  static const int maxCards = 20;

  final RecitsRepository _recits;
  final QuizRulesRepository _rules;
  final QuizProgressRepository _progress;
  final QuizClock _clock;
  final DevineRepository? _devine;
  final EpreuveRepository? _epreuve;
  final QuizTextsRepository? _texts;
  final SurahFactsRepository? _surahFacts;
  final MemorisationRepository? _memorisation;
  final Random _random;
  final Uuid _uuid;

  StartRevisionUseCase(
    this._recits,
    this._rules,
    this._progress,
    this._clock, {
    DevineRepository? devine,
    EpreuveRepository? epreuve,
    QuizTextsRepository? texts,
    SurahFactsRepository? surahFacts,
    MemorisationRepository? memorisation,
    Random? random,
    Uuid uuid = const Uuid(),
  }) : _devine = devine,
       _epreuve = epreuve,
       _texts = texts,
       _surahFacts = surahFacts,
       _memorisation = memorisation,
       _random = random ?? Random(),
       _uuid = uuid;

  static const String ref = 'revision';

  Future<QuizSession?> call() async {
    final existing = await _progress.inProgress(QuizSessionKind.revision, ref);
    final catalog = await _recits.catalog();
    if (existing != null) {
      return dropWithdrawnItems(existing, catalog, _progress);
    }

    final cards = await playableDueCards(
      _progress,
      catalog,
      _clock.today(),
      limit: maxCards,
    );
    if (cards.isEmpty) return null;

    final items = <QuizItem>[];
    for (final card in cards) {
      final value = card.key.value;
      if (value.startsWith('devine:') && _devine != null && _texts != null) {
        final item = devineReviewItem(
          card,
          await _devine.catalog(),
          await _texts.texts(),
          _random,
        );
        if (item != null) items.add(item);
        continue;
      }
      if (value.startsWith('epreuve:') && _epreuve != null && _texts != null) {
        try {
          final item = epreuveReviewItem(
            card,
            await _epreuve.catalog(),
            await _texts.texts(),
            _random,
          );
          if (item != null) items.add(item);
        } on StateError {
          // The Epreuve pack is installed only when its feature opens.
        }
        continue;
      }
      if (value.startsWith('sourate:') && _surahFacts != null) {
        final facts = await _surahFacts.catalog();
        final item = facts == null
            ? null
            : surahReviewItem(card, facts, _random);
        if (item != null) items.add(item);
        continue;
      }
      if (value.startsWith('memo:') &&
          _memorisation != null &&
          _surahFacts != null &&
          _texts != null) {
        final catalog = await _memorisation.catalog();
        final item = catalog == null
            ? null
            : memoReviewItem(
                card,
                catalog,
                await memoSurahNames(_surahFacts),
                await _texts.texts(),
                _random,
              );
        if (item != null) items.add(item);
        continue;
      }
      if (!value.startsWith('recit:')) {
        log('StartRevision: no revision yet for $value');
        continue;
      }
      final variant = RevisionVariant.select(
        catalog.variantsOf(value.substring('recit:'.length)),
      );
      if (variant == null) continue; // Deleted by playableDueCards.
      final question = variant.question;
      final mancheId = mancheOf(catalog, question)?.id ?? '';
      items.add(
        recitItem(
          question,
          random: _random,
          recitId: recitIdOf(catalog, mancheId),
          mancheId: mancheId,
          reformulated: variant.reformulated,
        ),
      );
    }
    if (items.isEmpty) return null;

    final now = _clock.nowUtc();
    return _progress.createSession(
      QuizSession(
        id: _uuid.v4(),
        kind: QuizSessionKind.revision,
        ref: ref,
        contentVersion: catalog.contentVersion,
        rules: ProgressRules.from(await _rules.rules()),
        params: QuizGameParams.revision,
        items: items,
        queue: [for (var i = 0; i < items.length; i++) QueueEntry(i)],
        position: 0,
        streak: 0,
        pendingHelp: HelpUsage.none,
        status: QuizSessionStatus.inProgress,
        result: null,
        answers: const [],
        createdAt: now,
        updatedAt: now,
      ),
    );
  }
}

/// Resumes the quick round in progress, or draws one: questions of
/// variant 1 from every story, or from [recitId] only, never answered
/// first, at random. [excludeQuestionId] (the question of the day) is
/// left out. No stars, no unlocking; mistakes go to the revision.
class StartQuickRoundUseCase {
  /// Ref of a quick round over every story.
  static const String allStories = 'all';

  final RecitsRepository _recits;
  final QuizRulesRepository _rules;
  final QuizProgressRepository _progress;
  final QuizClock _clock;
  final Random _random;
  final Uuid _uuid;

  StartQuickRoundUseCase(
    this._recits,
    this._rules,
    this._progress,
    this._clock, {
    Random? random,
    Uuid uuid = const Uuid(),
  }) : _random = random ?? Random(),
       _uuid = uuid;

  Future<QuizSession> call({String? recitId, String? excludeQuestionId}) async {
    final ref = recitId ?? allStories;
    final catalog = await _recits.catalog();
    final existing = await _progress.inProgress(
      QuizSessionKind.quickRound,
      ref,
    );
    if (existing != null) {
      return dropWithdrawnItems(existing, catalog, _progress);
    }

    final character = recitId == null
        ? null
        : catalog.recit(recitId)?.character;
    final pool = [
      for (final question in catalog.questions)
        if (question.variant == 1 &&
            question.id != excludeQuestionId &&
            (character == null || question.character == character))
          question,
    ];
    if (pool.isEmpty) throw StateError('No question for quick round $ref');
    final answered = await _progress.answeredKnowledgeKeys();
    bool isNew(RecitQuestion q) =>
        !answered.contains(KnowledgeKey.recit(q.factId).value);
    final fresh = pool.where(isNew).toList()..shuffle(_random);
    final seen = pool.where((q) => !isNew(q)).toList()..shuffle(_random);
    final rules = await _rules.rules();
    final picked = [...fresh, ...seen].take(rules.quickRoundQuestionCount);

    final items = [
      for (final question in picked)
        () {
          final manche = mancheOf(catalog, question);
          return recitItem(
            question,
            random: _random,
            recitId: manche == null ? '' : recitIdOf(catalog, manche.id),
            mancheId: manche?.id ?? '',
          );
        }(),
    ];
    final now = _clock.nowUtc();
    return _progress.createSession(
      QuizSession(
        id: _uuid.v4(),
        kind: QuizSessionKind.quickRound,
        ref: ref,
        contentVersion: catalog.contentVersion,
        rules: ProgressRules.from(rules),
        params: QuizGameParams.quickRound,
        items: items,
        queue: [for (var i = 0; i < items.length; i++) QueueEntry(i)],
        position: 0,
        streak: 0,
        pendingHelp: HelpUsage.none,
        status: QuizSessionStatus.inProgress,
        result: null,
        answers: const [],
        createdAt: now,
        updatedAt: now,
      ),
    );
  }
}

/// Records an answer at the time and local day of the quiz clock.
class RecordAnswerUseCase {
  final QuizProgressRepository _progress;
  final QuizClock _clock;

  RecordAnswerUseCase(this._progress, this._clock);

  Future<RecordAnswerResult> call({
    required String sessionId,
    required QueueEntry entry,
    required int? chosenIndex,
    int? durationMs,
  }) async {
    final (:ifRight, :ifWrong) = await followUps(sessionId, entry);
    final now = _clock.now();
    return _progress.recordAnswer(
      RecordAnswerCommand(
        sessionId: sessionId,
        entry: entry,
        chosenIndex: chosenIndex,
        durationMs: durationMs,
        answeredAt: now.toUtc(),
        localDate: _clock.today(),
        ifRight: ifRight,
        ifWrong: ifWrong,
      ),
    );
  }

  /// What the answer to [entry] adds at the end of the game: nothing, but in
  /// the exercises of the mastery path.
  @protected
  Future<({QuizItem? ifRight, QuizItem? ifWrong})> followUps(
    String sessionId,
    QueueEntry entry,
  ) async => (ifRight: null, ifWrong: null);
}

class SaveHelpUseCase {
  final QuizProgressRepository _progress;

  SaveHelpUseCase(this._progress);

  Future<void> call(String sessionId, HelpUsage help) =>
      _progress.saveHelp(sessionId, help);
}

/// « N à revoir », the same everywhere (quiz home, revision, prototype
/// page, notification): the turns left in the revision in progress, or
/// the cards due today that can be shown (at most
/// [StartRevisionUseCase.maxCards], the size of one revision).
class CountDueReviewsUseCase {
  final RecitsRepository _recits;
  final QuizProgressRepository _progress;
  final QuizClock _clock;

  CountDueReviewsUseCase(this._recits, this._progress, this._clock);

  Future<int> call() async {
    final inProgress = await _progress.inProgress(
      QuizSessionKind.revision,
      StartRevisionUseCase.ref,
    );
    if (inProgress != null) {
      return inProgress.queue.length - inProgress.position;
    }
    final due = await playableDueCards(
      _progress,
      await _recits.catalog(),
      _clock.today(),
      limit: StartRevisionUseCase.maxCards,
    );
    return due.length;
  }
}
