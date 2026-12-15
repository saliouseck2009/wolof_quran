import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/repositories/quiz/recits_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/answer_outcome.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/progress_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/review_card.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/review_scheduler.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/round_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/entities/quiz/recits_catalog.dart';

import '../../support/quiz/installed_dist.dart';

const _monday = LocalDate(2026, 12, 14);
final _key = KnowledgeKey.recit('musa-MS13');

void main() {
  final scheduler = ReviewScheduler(ProgressRules.defaults);

  ReviewCard? answer(
    ReviewCard? card,
    AnswerOutcome outcome,
    AnswerContext context,
    LocalDate today, {
    ReviewScheduler? using,
  }) => (using ?? scheduler).apply(
    card: card,
    key: _key,
    questionId: 'musa-MS13-v1',
    outcome: outcome,
    context: context,
    today: today,
  );

  group('KnowledgeKey', () {
    test('one key per fact, whatever the variant', () {
      expect(KnowledgeKey.recit('musa-MS13').value, 'recit:musa-MS13');
      expect(KnowledgeKey.recit('musa-MS13'), KnowledgeKey.recit('musa-MS13'));
      expect(KnowledgeKey.recit('musa-MS13').game, 'recits');
    });

    test('accepts the keys of the later games without a schema change', () {
      expect(KnowledgeKey.epreuve(18, 10, 'A').value, 'epreuve:18:10:A');
      expect(KnowledgeKey.epreuve(18, 10, 'B').game, 'epreuve');
      expect(
        KnowledgeKey.devine(36, listening: true).value,
        'devine:36:ecoute',
      );
      expect(
        KnowledgeKey.devine(36, listening: false).value,
        'devine:36:lecture',
      );
      expect(KnowledgeKey.sourate('s-112-01').game, 'sourates');
      expect(() => KnowledgeKey.epreuve(1, 1, 'C'), throwsArgumentError);
    });

    test('parses stored keys, refuses unknown ones', () {
      expect(KnowledgeKey.parse('recit:musa-MS13'), _key);
      expect(() => KnowledgeKey.parse('quiz:1'), throwsFormatException);
      expect(() => KnowledgeKey.parse('recit:'), throwsFormatException);
      expect(() => KnowledgeKey.parse('nothing'), throwsFormatException);
    });
  });

  group('AnswerOutcome', () {
    test('alone, with help, wrong', () {
      expect(
        AnswerOutcome.of(correct: true, help: HelpUsage.none),
        AnswerOutcome.alone,
      );
      expect(
        AnswerOutcome.of(
          correct: true,
          help: const HelpUsage(removedChoice: 2),
        ),
        AnswerOutcome.withHelp,
      );
      expect(
        AnswerOutcome.of(
          correct: true,
          help: const HelpUsage(verseShown: true),
        ),
        AnswerOutcome.withHelp,
      );
      expect(
        AnswerOutcome.of(
          correct: false,
          help: const HelpUsage(verseShown: true),
        ),
        AnswerOutcome.wrong,
      );
    });

    test('helps survive a round trip through the database', () {
      const help = HelpUsage(removedChoice: 1, verseShown: true);
      expect(HelpUsage.fromJson(help.toJson()), help);
      expect(HelpUsage.fromJson(null), HelpUsage.none);
      for (final outcome in AnswerOutcome.values) {
        expect(AnswerOutcome.fromStorage(outcome.storageName), outcome);
      }
    });
  });

  group('ReviewScheduler', () {
    test('a mistake in a round creates a card due the next day', () {
      final card = answer(
        null,
        AnswerOutcome.wrong,
        AnswerContext.play,
        _monday,
      )!;

      expect(card.key, _key);
      expect(card.game, 'recits');
      expect(card.stepIndex, 0);
      expect(card.dueDate, const LocalDate(2026, 12, 15));
      expect(card.lastWrongDate, _monday);
      expect(card.lapses, 1);
      expect(card.isDue(_monday), isFalse);
      expect(card.isDue(const LocalDate(2026, 12, 15)), isTrue);
    });

    test('a new mistake resets the existing card: no duplicate', () {
      final atSeven = ReviewCard(
        key: _key,
        game: 'recits',
        stepIndex: 2,
        dueDate: const LocalDate(2026, 12, 30),
        lapses: 1,
      );

      final card = answer(
        atSeven,
        AnswerOutcome.wrong,
        AnswerContext.play,
        _monday,
      )!;

      expect(card.key, _key);
      expect(card.stepIndex, 0);
      expect(card.dueDate, const LocalDate(2026, 12, 15));
      expect(card.lapses, 2);
    });

    test('a right answer outside a revision changes nothing', () {
      final card = ReviewCard(
        key: _key,
        game: 'recits',
        stepIndex: 1,
        dueDate: const LocalDate(2026, 12, 20),
      );
      for (final outcome in [AnswerOutcome.alone, AnswerOutcome.withHelp]) {
        expect(answer(card, outcome, AnswerContext.play, _monday), isNull);
        expect(answer(null, outcome, AnswerContext.play, _monday), isNull);
      }
    });

    test('acceptance: Monday mistake, Tuesday alone → back on Friday', () {
      final monday = answer(
        null,
        AnswerOutcome.wrong,
        AnswerContext.play,
        _monday,
      )!;
      final tuesday = monday.dueDate;
      expect(tuesday, const LocalDate(2026, 12, 15));

      final afterAlone = answer(
        monday,
        AnswerOutcome.alone,
        AnswerContext.revision,
        tuesday,
      )!;

      expect(afterAlone.stepIndex, 1);
      expect(afterAlone.dueDate, const LocalDate(2026, 12, 18)); // Friday
    });

    test('acceptance: right with help → back the next day, same step', () {
      final monday = answer(
        null,
        AnswerOutcome.wrong,
        AnswerContext.play,
        _monday,
      )!;

      final afterHelp = answer(
        monday,
        AnswerOutcome.withHelp,
        AnswerContext.revision,
        monday.dueDate,
      )!;

      expect(afterHelp.stepIndex, 0);
      expect(afterHelp.dueDate, const LocalDate(2026, 12, 16));
    });

    test('steps 1 → 3 → 7 → 21, then mastered and never due again', () {
      var card = answer(
        null,
        AnswerOutcome.wrong,
        AnswerContext.play,
        _monday,
      )!;
      final dueDates = <LocalDate>[];
      for (var i = 0; i < 3; i++) {
        card = answer(
          card,
          AnswerOutcome.alone,
          AnswerContext.revision,
          card.dueDate,
        )!;
        dueDates.add(card.dueDate);
      }
      // Tue +3 = Fri 18; Fri +7 = Fri 25; Fri 25 +21 = Fri 15 Jan.
      expect(dueDates, const [
        LocalDate(2026, 12, 18),
        LocalDate(2026, 12, 25),
        LocalDate(2027, 1, 15),
      ]);
      expect(card.stepIndex, 3);
      expect(card.mastered, isFalse);

      final mastered = answer(
        card,
        AnswerOutcome.alone,
        AnswerContext.revision,
        card.dueDate,
      )!;

      expect(mastered.mastered, isTrue);
      expect(mastered.masteredDate, const LocalDate(2027, 1, 15));
      expect(mastered.isDue(const LocalDate(2030, 1, 1)), isFalse);
    });

    test('with help at step 21 is not mastered: same step', () {
      final card = ReviewCard(
        key: _key,
        game: 'recits',
        stepIndex: 3,
        dueDate: _monday,
      );

      final after = answer(
        card,
        AnswerOutcome.withHelp,
        AnswerContext.revision,
        _monday,
      )!;

      expect(after.mastered, isFalse);
      expect(after.stepIndex, 3);
      expect(after.dueDate, _monday.addDays(21));
    });

    test('a mistake on a mastered card brings it back', () {
      final mastered = ReviewCard(
        key: _key,
        game: 'recits',
        stepIndex: 3,
        dueDate: _monday,
        mastered: true,
        masteredDate: _monday,
      );

      final card = answer(
        mastered,
        AnswerOutcome.wrong,
        AnswerContext.play,
        _monday,
      )!;

      expect(card.mastered, isFalse);
      expect(card.masteredDate, isNull);
      expect(card.isDue(const LocalDate(2026, 12, 15)), isTrue);
    });

    test('a mistake in a revision sends the card back to step 1', () {
      final card = ReviewCard(
        key: _key,
        game: 'recits',
        stepIndex: 2,
        dueDate: _monday,
        lapses: 1,
      );

      final after = answer(
        card,
        AnswerOutcome.wrong,
        AnswerContext.revision,
        _monday,
      )!;

      expect(after.stepIndex, 0);
      expect(after.dueDate, const LocalDate(2026, 12, 15));
      expect(after.lapses, 2);
    });

    test('the second attempt of a revision never changes the card', () {
      final card = ReviewCard(
        key: _key,
        game: 'recits',
        stepIndex: 0,
        dueDate: const LocalDate(2026, 12, 15),
      );
      for (final outcome in AnswerOutcome.values) {
        expect(
          answer(card, outcome, AnswerContext.revisionRetry, _monday),
          isNull,
        );
      }
    });

    test('rules come from the regles pack values', () {
      final custom = ReviewScheduler(
        const ProgressRules(
          reviewStepsDays: [2, 5],
          errorReturnStep: 1,
          hintKeepsStep: false,
          stars: {},
        ),
      );

      final card = answer(
        null,
        AnswerOutcome.wrong,
        AnswerContext.play,
        _monday,
        using: custom,
      )!;
      expect(card.dueDate, _monday.addDays(2));

      // hint_keeps_step false: with help counts as alone.
      final next = answer(
        card,
        AnswerOutcome.withHelp,
        AnswerContext.revision,
        _monday,
        using: custom,
      )!;
      expect(next.stepIndex, 1);
      expect(next.dueDate, _monday.addDays(5));

      final mastered = answer(
        next,
        AnswerOutcome.alone,
        AnswerContext.revision,
        _monday,
        using: custom,
      )!;
      expect(mastered.mastered, isTrue);
    });

    test('a card beyond shorter new steps is clamped, not lost', () {
      final shorter = ReviewScheduler(
        const ProgressRules(
          reviewStepsDays: [1, 3],
          errorReturnStep: 1,
          hintKeepsStep: true,
          stars: {},
        ),
      );
      final card = ReviewCard(
        key: _key,
        game: 'recits',
        stepIndex: 3,
        dueDate: _monday,
      );

      final after = answer(
        card,
        AnswerOutcome.withHelp,
        AnswerContext.revision,
        _monday,
        using: shorter,
      )!;

      expect(after.stepIndex, 1);
      expect(after.dueDate, _monday.addDays(3));
    });
  });

  group('ProgressRules', () {
    test('frozen from the regles pack and read back from a game', () {
      const fromPack = QuizRules(
        reviewStepsDays: [1, 2, 4],
        errorReturnStep: 2,
        hintKeepsStep: false,
        stars: {3: 'tout seul'},
        games: {},
        activeWaves: {1},
      );
      final frozen = ProgressRules.from(fromPack);

      final restored = ProgressRules.fromJson(frozen.toJson());

      expect(restored, frozen);
      expect(restored.errorStepIndex, 1);
    });

    test('a game keeps its rules when the pack changes', () {
      final frozenJson = ProgressRules.defaults.toJson();
      // The pack now says [2, 4]; the game still reads its frozen rules.
      final restored = ProgressRules.fromJson(frozenJson);
      expect(restored.reviewStepsDays, [1, 3, 7, 21]);
    });

    test('missing values fall back to the defaults', () {
      expect(ProgressRules.fromJson({}), ProgressRules.defaults);
    });
  });

  group('RoundRules', () {
    test('stars 3 / 2 / 1', () {
      const a = AnswerOutcome.alone;
      const h = AnswerOutcome.withHelp;
      const w = AnswerOutcome.wrong;
      expect(RoundRules.stars([a, a, a, a]), 3);
      expect(RoundRules.stars([a, h, a, a]), 2);
      expect(RoundRules.stars([a, h, w, a]), 1);
      expect(RoundRules.stars([w]), 1);
    });

    test('replaying keeps the best mark', () {
      expect(RoundRules.bestStars(null, 1), 1);
      expect(RoundRules.bestStars(2, 1), 2);
      expect(RoundRules.bestStars(2, 3), 3);
    });

    test('round 1 always open, round N after round N-1', () {
      expect(RoundRules.isUnlocked(1, {}), isTrue);
      expect(RoundRules.isUnlocked(2, {}), isFalse);
      expect(RoundRules.isUnlocked(2, {1}), isTrue);
      expect(RoundRules.isUnlocked(3, {1}), isFalse);
      expect(RoundRules.isUnlocked(3, {1, 2}), isTrue);
    });

    test('streak: right answers in a row, reset by a mistake', () {
      var streak = 0;
      for (final outcome in [
        AnswerOutcome.alone,
        AnswerOutcome.withHelp,
        AnswerOutcome.alone,
      ]) {
        streak = RoundRules.nextStreak(streak, outcome);
      }
      expect(streak, 3);
      expect(RoundRules.nextStreak(streak, AnswerOutcome.wrong), 0);
    });

    test('a retry comes back after two other questions, or at the end', () {
      // Queue of 5, mistake on the first: two questions in between.
      expect(RoundRules.retryInsertIndex(position: 0, queueLength: 5), 3);
      // Mistake on the fourth of 5: only one left, so at the end.
      expect(RoundRules.retryInsertIndex(position: 3, queueLength: 5), 5);
      // Mistake on the last one: right after it.
      expect(RoundRules.retryInsertIndex(position: 4, queueLength: 5), 5);
      // A single card.
      expect(RoundRules.retryInsertIndex(position: 0, queueLength: 1), 1);
    });

    test('shuffled order is a permutation, fixed by the seed', () {
      final order = RoundRules.shuffledOrder(3, Random(1));
      expect(order.toSet(), {0, 1, 2});
      expect(RoundRules.shuffledOrder(3, Random(1)), order);
    });
  });

  group('RevisionVariant on the real content', () {
    late InstalledDist dist;
    late RecitsCatalog catalog;

    setUpAll(() async {
      dist = await InstalledDist.create();
      catalog = await RecitsRepositoryImpl(dist.store).catalog();
    });
    tearDownAll(() => dist.dispose());

    test('variant 2, labelled « Formulée autrement »', () {
      final variant = RevisionVariant.select(catalog.variantsOf('musa-MS05'))!;
      expect(variant.question.id, 'musa-MS05-v2');
      expect(variant.reformulated, isTrue);
    });

    test('musa-MS13: v2 withdrawn, so v1 without the label', () {
      final variant = RevisionVariant.select(catalog.variantsOf('musa-MS13'))!;
      expect(variant.question.id, 'musa-MS13-v1');
      expect(variant.reformulated, isFalse);
    });

    test('no usable variant: the card is skipped', () {
      expect(RevisionVariant.select(const []), isNull);
      expect(RevisionVariant.select(catalog.variantsOf('musa-MS99')), isNull);
    });

    test('every fact of the content has a variant to show', () {
      final facts = {for (final q in catalog.questions) q.factId};
      expect(facts, hasLength(140));
      for (final fact in facts) {
        expect(RevisionVariant.select(catalog.variantsOf(fact)), isNotNull);
      }
      final reformulated = facts
          .where(
            (f) => RevisionVariant.select(catalog.variantsOf(f))!.reformulated,
          )
          .length;
      expect(reformulated, 135);
    });
  });
}
