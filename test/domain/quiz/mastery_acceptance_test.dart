// Acceptance tests of the mastery path (PROPOSITION-MAITRISE-SOURATE.md,
// section 9), on the real content. Make them pass by fixing the code, never
// by weakening one.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/repositories/quiz/epreuve_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_rules_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/mastery.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';

import '../../support/quiz/installed_dist.dart';

void main() {
  // The state of a verse does not depend on the language, but its wrong
  // answers do: two verses may read the same in one of them only.
  for (final language in ['fr', 'en']) {
    group('In $language:', () => _path(language));
  }
}

void _path(String language) {
  late InstalledDist dist;
  late MasteryCatalog catalog;
  late MasteryPlan plan;
  late MasteryGenerator generator;
  const rules = MasteryRules();
  const today = LocalDate(2026, 12, 23);

  setUpAll(() async {
    dist = await InstalledDist.create(packIds: ['regles', 'textes', 'epreuve']);
    final epreuve = await EpreuveRepositoryImpl(
      dist.store,
      language: () async => language,
    ).catalog();
    catalog = MasteryCatalog(
      translation: epreuve.translations,
      isolatedLetters: epreuve.isolatedLetters,
    );
    plan = MasteryPlan(catalog, rules);
    generator = MasteryGenerator(catalog, rules);
  });
  tearDownAll(() => dist.dispose());

  final surahs = [for (var surah = 1; surah <= 114; surah++) surah];

  MasteryState answer(
    MasteryState state,
    MasteryStage stage, {
    MasteryDirection direction = MasteryDirection.forward,
    required bool right,
    LocalDate on = today,
  }) => state.answered(
    stage,
    direction: direction,
    right: right,
    today: on,
    checkDays: rules.checkDays,
  );

  /// What the player reads: the letters, without the pause marks.
  final marks = RegExp('[\u0610-\u061A\u06D6-\u06ED\u0640\\s]');
  String arabic(String ref) {
    final [surah, ayah] = ref.split(':').map(int.parse).toList();
    return quran.getVerse(surah, ayah).replaceAll(marks, '');
  }

  group('Verses to know', () {
    test('every verse of the Quran, once per text, but the isolated '
        'letters', () {
      var known = 0;
      var letters = 0;
      var repeats = 0;
      for (final surah in surahs) {
        final verses = catalog.versesOf(surah);
        known += verses.length;
        for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) {
          final first = catalog.verseToKnow(surah, ayah);
          if (first == null) {
            letters++;
            continue;
          }
          expect(verses, contains(first), reason: '$surah:$ayah');
          if (first != ayah) repeats++;
        }
      }
      expect((known, letters, repeats), (6122, 20, 94));
    });

    test('a repeated text is the same to the vowel, so its meaning is too', () {
      final different = <String>[];
      for (final surah in surahs) {
        for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++) {
          final first = catalog.verseToKnow(surah, ayah);
          if (first != null &&
              arabic('$surah:$ayah') != arabic('$surah:$first')) {
            different.add('$surah:$ayah / $surah:$first');
          }
        }
      }
      expect(different, isEmpty);
    });

    test('Ar-Rahman: its refrain is learned once', () {
      expect(catalog.versesOf(55), hasLength(48));
      expect(catalog.verseToKnow(55, 77), 13);
    });
  });

  group('Steps', () {
    test('the figures announced to Saliou', () {
      ({int verses, int steps, int questions}) of(int surah) => (
        verses: catalog.versesOf(surah).length,
        steps: plan.stepsOf(surah).length,
        questions: plan.questionCount(surah),
      );
      expect(of(103), (verses: 3, steps: 1, questions: 9));
      expect(of(108), (verses: 3, steps: 1, questions: 9));
      expect(of(110), (verses: 3, steps: 1, questions: 9));
      expect(of(114), (verses: 6, steps: 1, questions: 18));
      expect(of(93), (verses: 11, steps: 2, questions: 33));
      expect(of(67), (verses: 30, steps: 4, questions: 90));
      expect(of(78), (verses: 40, steps: 6, questions: 120));
      expect(of(36), (verses: 82, steps: 12, questions: 246));
      expect(of(18), (verses: 109, steps: 20, questions: 327));
      expect(of(2), (verses: 283, steps: 79, questions: 849));
    });

    test('the 114 surahs: every verse is shown in one step, every verse to '
        'know is asked in one step', () {
      for (final surah in surahs) {
        final steps = plan.stepsOf(surah);
        expect([
          for (final step in steps)
            for (var ayah = step.start; ayah <= step.end; ayah++) ayah,
        ], List.generate(quran.getVerseCount(surah), (i) => i + 1));
        expect([
          for (final step in steps) ...step.verses,
        ], catalog.versesOf(surah));
        for (final step in steps) {
          expect(step.verses, isNotEmpty);
          expect(step.verses.length, lessThanOrEqualTo(9));
          expect(step.verses.first, greaterThanOrEqualTo(step.start));
          expect(step.verses.last, lessThanOrEqualTo(step.end));
        }
      }
    });
  });

  group('Questions', () {
    test('every verse, both ways: one right answer, no two alike', () {
      final random = Random(1);
      for (final surah in surahs) {
        for (final step in plan.stepsOf(surah)) {
          for (final ayah in step.verses) {
            for (final direction in MasteryDirection.values) {
              final question = generator.question(
                step,
                ayah,
                direction,
                random,
              );
              final refs = question.refs;
              final reason = '$surah:$ayah $refs';
              expect(refs.first, '$surah:$ayah', reason: reason);
              expect(
                refs,
                hasLength(
                  catalog.wordsOf(surah, ayah) > rules.longVerseWords ? 3 : 4,
                ),
                reason: reason,
              );
              expect(refs.map(arabic).toSet(), hasLength(refs.length));
              expect(
                refs.map((ref) => catalog.translation[ref]).toSet(),
                hasLength(refs.length),
                reason: reason,
              );
              for (var i = 0; i < refs.length; i++) {
                for (var j = i + 1; j < refs.length; j++) {
                  expect(
                    catalog.lookAlike(refs[i], refs[j]),
                    isFalse,
                    reason: reason,
                  );
                }
              }
            }
          }
        }
      }
    });

    test('the wrong answers come from the surah itself, but in the three '
        'surahs of three verses', () {
      final random = Random(2);
      final outside = <int>{};
      for (final surah in surahs) {
        for (final step in plan.stepsOf(surah)) {
          for (final ayah in step.verses) {
            final refs = generator
                .question(step, ayah, MasteryDirection.forward, random)
                .refs;
            final away = refs.where((ref) => !ref.startsWith('$surah:'));
            if (away.isEmpty) continue;
            outside.add(surah);
            expect(away, hasLength(1), reason: '$surah:$ayah $refs');
          }
        }
      }
      expect(outside, {103, 108, 110});
    });

    test('the length rarely gives the answer away', () {
      // The right answer is neither the longest nor the shortest by far.
      final random = Random(3);
      var asked = 0;
      var alone = 0;
      for (final surah in surahs) {
        for (final step in plan.stepsOf(surah)) {
          for (final ayah in step.verses) {
            final words = [
              for (final ref
                  in generator
                      .question(step, ayah, MasteryDirection.backward, random)
                      .refs)
                catalog.wordsOf(
                  int.parse(ref.split(':').first),
                  int.parse(ref.split(':').last),
                ),
            ];
            asked++;
            final wrong = words.skip(1);
            if (wrong.every((w) => w > words.first * 2) ||
                wrong.every((w) => w * 2 < words.first)) {
              alone++;
            }
          }
        }
      }
      expect(alone / asked, lessThan(0.02), reason: '$alone of $asked');
    });

    test('the choices change from one try to the next', () {
      final step = plan.stepsOf(67)[1];
      final seen = {
        for (var seed = 0; seed < 20; seed++)
          (generator
                  .question(
                    step,
                    step.verses.first,
                    MasteryDirection.forward,
                    Random(seed),
                  )
                  .refs
                  .skip(1)
                  .toList()
                ..sort())
              .join(','),
      };
      expect(seen.length, greaterThan(5));
    });

    test('2:282, the longest verse, can be asked', () {
      final step = plan.stepsOf(2).firstWhere((s) => s.verses.contains(282));
      expect(
        generator.question(step, 282, MasteryDirection.forward, Random(4)).refs,
        hasLength(3),
      );
    });
  });

  group('Learning a verse', () {
    const fresh = MasteryState();
    const learned = MasteryState(rightInRow: 2, learnedOn: today);
    const forward = MasteryDirection.forward;
    const backward = MasteryDirection.backward;
    const practice = MasteryStage.practice;
    const confirmation = MasteryStage.confirmation;
    const upkeep = MasteryStage.upkeep;

    test('one right answer each way, one after the other', () {
      expect(fresh.nextDirection, forward);
      final once = answer(fresh, practice, right: true);
      expect(once.isLearned, isFalse);
      expect(once.nextDirection, backward);
      // The same way again proves nothing more.
      expect(answer(once, practice, right: true).isLearned, isFalse);
      final both = answer(once, practice, direction: backward, right: true);
      expect(both.isLearned, isTrue);
      expect(both.learnedOn, today);
      expect(both.isConfirmed, isFalse);
    });

    test('a mistake starts the count again', () {
      final missed = answer(
        answer(fresh, practice, right: true),
        practice,
        direction: backward,
        right: false,
      );
      expect(missed.isLearned, isFalse);
      expect(missed.nextDirection, forward);
      expect(missed.lapses, 1);
    });

    test('nothing is confirmed on the day it was learned', () {
      expect(learned.canConfirm(today), isFalse);
      expect(answer(learned, confirmation, right: true), learned);
      // The clock set back does not help.
      expect(learned.canConfirm(today.addDays(-1)), isFalse);

      final tomorrow = today.addDays(1);
      expect(learned.canConfirm(tomorrow), isTrue);
      final done = answer(learned, confirmation, right: true, on: tomorrow);
      expect(done.isConfirmed, isTrue);
      expect(done.confirmedOn, tomorrow);
      expect(done.canConfirm(tomorrow), isFalse);
    });

    test('a verse missed when confirming is to learn again', () {
      final missed = answer(
        learned,
        confirmation,
        right: false,
        on: today.addDays(1),
      );
      expect(missed.isLearned, isFalse);
      expect(missed.nextDirection, forward);
      expect(missed.lapses, 1);
    });

    test('a confirmed verse stays confirmed', () {
      const done = MasteryState(
        rightInRow: 2,
        learnedOn: today,
        confirmedOn: LocalDate(2026, 12, 24),
      );
      expect(answer(done, practice, right: false, on: today.addDays(3)), done);
    });

    test('it is checked after one, three and six months, then left alone', () {
      var state = answer(
        learned,
        confirmation,
        right: true,
        on: today.addDays(1),
      );
      var day = today.addDays(1);
      for (final days in [30, 90, 180]) {
        expect(state.canCheck(day.addDays(days - 1)), isFalse);
        day = day.addDays(days);
        expect(state.canCheck(day), isTrue, reason: '$days');
        state = answer(state, upkeep, right: true, on: day);
        expect(state.needsRefresh, isFalse);
      }
      expect(state.checkOn, isNull);
      expect(state.canCheck(day.addDays(1000)), isFalse);
      expect(state.isConfirmed, isTrue);
    });

    test('missed in a check: asked again the next day, never lost', () {
      final day = today.addDays(31);
      final missed = answer(
        answer(learned, confirmation, right: true, on: today.addDays(1)),
        upkeep,
        right: false,
        on: day,
      );
      expect(missed.isConfirmed, isTrue);
      expect(missed.needsRefresh, isTrue);
      expect(missed.lapses, 1);
      expect(missed.canCheck(day), isFalse);
      expect(missed.canCheck(day.addDays(1)), isTrue);

      final again = answer(missed, upkeep, right: true, on: day.addDays(1));
      expect(again.needsRefresh, isFalse);
      // The months are counted from the start again.
      expect(again.checkOn, day.addDays(31));
    });

    test('a check asks what waits for the longest time first', () {
      final states = {
        for (var ayah = 1; ayah <= 30; ayah++)
          ayah: MasteryState(
            rightInRow: 2,
            learnedOn: today,
            confirmedOn: today,
            checkOn: today.addDays(ayah),
          ),
      };
      final asked = MasterySeries.upkeep(
        states,
        today.addDays(20),
        Random(1),
        max: 10,
      );
      expect(
        {for (final ask in asked) ask.id},
        {for (var ayah = 1; ayah <= 10; ayah++) ayah},
      );
    });
  });

  group('Playing', () {
    /// Plays [surah] day after day until its medal, or [maxDays]. Returns
    /// the days and questions it took; days is null without a medal.
    ({int? days, int questions}) play(
      int surah,
      Random random,
      bool Function(MasteryAsk ask) isRight, {
      int maxDays = 30,
    }) {
      final steps = plan.stepsOf(surah);
      final states = {
        for (final ayah in catalog.versesOf(surah)) ayah: const MasteryState(),
      };
      var questions = 0;
      for (var day = 0; day < maxDays; day++) {
        final date = today.addDays(day);
        for (final ask in MasterySeries.confirmation(states, date, random)) {
          expect(plan.hasMedal(surah, states), isFalse);
          questions++;
          states[ask.id] = answer(
            states[ask.id]!,
            MasteryStage.confirmation,
            right: isRight(ask),
            on: date,
          );
        }
        for (final step in steps) {
          final queue = MasterySeries.practice(step.verses, states, random);
          while (queue.isNotEmpty) {
            final ask = queue.removeAt(0);
            questions++;
            final state = states[ask.id] = answer(
              states[ask.id]!,
              MasteryStage.practice,
              direction: ask.direction,
              right: isRight(ask),
              on: date,
            );
            final again = MasterySeries.followUp(ask.id, state);
            if (again != null) queue.add(again);
          }
        }
        if (plan.hasMedal(surah, states)) {
          return (days: day + 1, questions: questions);
        }
      }
      return (days: null, questions: questions);
    }

    test('someone who knows: two days, the announced number of questions, '
        'for the 114 surahs', () {
      for (final surah in surahs) {
        expect(play(surah, Random(surah), (_) => true), (
          days: 2,
          questions: plan.questionCount(surah),
        ), reason: '$surah');
      }
    });

    test('one verse missed on the second day costs that verse only', () {
      var asked = 0;
      final result = play(114, Random(5), (ask) {
        // Learned both ways, then missed on the second day.
        return ask.id != 3 || ++asked != 3;
      });
      // The miss is one of the 18 questions; then two to learn the verse
      // again and one to confirm it on the third day.
      expect(result, (days: 3, questions: 18 + 3));
    });

    test('answering at random never earns Al-Mulk in five days', () {
      for (var seed = 0; seed < 1000; seed++) {
        final random = Random(seed);
        final result = play(67, random, (ask) {
          final long = catalog.wordsOf(67, ask.id) > rules.longVerseWords;
          return random.nextInt(long ? rules.longChoices : rules.choices) == 0;
        }, maxDays: 5);
        expect(result.days, isNull, reason: 'seed $seed');
      }
    });
  });

  test('the settings of the content are the ones written in the app', () async {
    expect((await QuizRulesRepositoryImpl(dist.store).rules()).mastery, rules);
  });
}
