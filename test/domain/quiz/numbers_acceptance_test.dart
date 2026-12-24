// The numbers of the surahs, known by heart (PROPOSITION-MAITRISE-SOURATE.md,
// section 11), on the real content.
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/mastery.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/domain/usecases/quiz/collection_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/mastery_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/numbers_usecases.dart';

import '../../support/quiz/numbers_play.dart';
import '../../support/quiz/quiz_game_harness.dart';

const _first = NumberGroup(1, 6);

void main() {
  late QuizGameHarness h;

  setUp(() async {
    h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates', 'epreuve'],
    );
  });
  tearDown(() => h.dispose());

  Future<SurahCollection> load() async => (await h.collection())!;

  test('19 groups hold the 114 surahs, each once', () {
    final groups = NumberGroup.all(6);
    expect(groups, hasLength(19));
    expect(groups.expand((g) => g.surahs), [for (var n = 1; n <= 114; n++) n]);
    // A size that does not divide 114.
    expect(NumberGroup.all(10).last, const NumberGroup(111, 114));
    for (final group in groups) {
      expect(
        StartNumbersUseCase.groupOf(StartNumbersUseCase.groupRef(group)),
        group,
      );
    }
    expect(StartNumbersUseCase.groupOf(StartNumbersUseCase.allRef), isNull);
  });

  test('all the questions: the right answer is right, the others are '
      'neighbours', () async {
    final names = (await h.surahFacts.catalog())!.names;
    for (var surah = 1; surah <= 114; surah++) {
      for (final direction in MasteryDirection.values) {
        final item = await h.numberItems.choose(surah, direction);
        final forward = direction == MasteryDirection.forward;
        String shown(int n) => forward ? '$n' : names[n]!;
        expect(item.correctChoice.text, shown(surah));
        expect(item.question, contains(forward ? names[surah] : '$surah'));
        expect(item.choices.map((c) => c.text).toSet(), hasLength(4));
        for (final (i, choice) in item.choices.indexed) {
          final other = NumberItems.surahOf(item, i);
          expect(choice.text, shown(other));
          expect((other - surah).abs(), lessThanOrEqualTo(4));
        }
      }
      final typed = await h.numberItems.type(surah);
      expect(NumberItems.isTyped(typed), isTrue);
      expect(typed.choices, hasLength(114));
      expect(typed.correctIndex, surah - 1);
      expect(NumberItems.surahOf(typed, typed.correctIndex), surah);
    }
  });

  test('a group in two days: read, asked both ways, then typed', () async {
    var collection = await load();
    expect(collection.next, MasteryNextKind.discover);
    expect(collection.openGroup!.group, _first);

    await h.discoverNumbers(_first);
    collection = await load();
    expect(collection.next, MasteryNextKind.practise);
    expect(collection.of(3).state, SurahCollectionState.inProgress);

    final practice = await h.playNumbers(
      await h.numbers.start.practice(_first),
    );
    expect(practice.kind, QuizSessionKind.masteryPractice);
    final asked = <int, String>{};
    for (final answer in practice.answers) {
      final item = practice.items[answer.itemIndex];
      expect(NumberItems.isTyped(item), isFalse);
      asked[item.link.surah] =
          '${asked[item.link.surah] ?? ''}${item.context['format']}';
    }
    expect(asked, {for (var n = 1; n <= 6; n++) n: 'AB'});

    // Nothing to win on the same day; the next group can be learned.
    expect(await h.numbers.start.confirm(), isNull);
    collection = await load();
    expect((collection.learned, collection.completedCount), (6, 0));
    expect(collection.of(1).stepsDone, 2);
    expect(collection.next, MasteryNextKind.discover);
    expect(collection.openGroup!.group, const NumberGroup(7, 12));

    h.nextDay();
    collection = await load();
    expect(
      (collection.next, collection.toConfirm),
      (MasteryNextKind.confirm, 6),
    );
    final confirmation = (await h.numbers.start.confirm())!;
    expect(confirmation.items.every(NumberItems.isTyped), isTrue);
    await h.playNumbers(confirmation);
    collection = await load();
    expect((collection.completedCount, collection.toConfirm), (6, 0));
    expect(collection.of(1).stepsDone, CollectedSurah.steps);
  });

  test('a wrong number typed: that surah is to learn again, the others are '
      'won', () async {
    await h.learnNumbers(_first);
    h.nextDay();
    await h.playNumbers(
      await h.numbers.start.confirm(),
      right: (item) => item.link.surah != 4,
    );
    var collection = await load();
    expect(collection.completedCount, 5);
    expect(collection.of(4).number.isLearned, isFalse);
    expect(collection.of(4).number.lapses, 1);
    expect(collection.next, MasteryNextKind.practise);
    expect(collection.openGroup!.group, _first);

    // Only the missed one is asked again, then confirmed another day.
    final again = await h.playNumbers(await h.numbers.start.practice(_first));
    expect({for (final i in again.items) i.link.surah}, {4});
    expect((await load()).completedCount, 5);
    h.nextDay();
    await h.confirmNumbers();
    collection = await load();
    expect(collection.completedCount, 6);
  });

  test('a mistake while learning: the count of that number starts '
      'again', () async {
    await h.discoverNumbers(_first);
    var missed = false;
    final session = await h.playNumbers(
      await h.numbers.start.practice(_first),
      right: (item) {
        if (missed || item.link.surah != 2) return true;
        missed = true;
        return false;
      },
    );
    final second = [
      for (final answer in session.answers)
        if (session.items[answer.itemIndex].link.surah == 2)
          answer.outcome.isCorrect,
    ];
    expect(second.first, isFalse);
    expect(second.skip(1), [true, true]);
    expect((await load()).learned, 6);
  });

  test('the checks: after 1, 3 then 6 months, then nothing more', () async {
    await h.learnNumbers(_first);
    h.nextDay();
    await h.confirmNumbers();
    for (final days in [30, 90, 180]) {
      h.nextDay(days - 1);
      expect(await h.numbers.start.check(), isNull, reason: '$days');
      h.nextDay();
      expect((await load()).toCheck, 6, reason: '$days');
      final check = (await h.numbers.start.check())!;
      expect(check.items.every(NumberItems.isTyped), isTrue);
      await h.playNumbers(check);
    }
    h.nextDay(2000);
    expect((await load()).toCheck, 0);
  });

  test('what is learned here and what is learned of the verses do not '
      'mix', () async {
    await h.learnNumbers(_first);
    expect(await h.masteryRepository.allVerses(), isEmpty);
    expect(await h.masteryRepository.medals(), isEmpty);
    expect((await h.loadMastery(1)).started, isFalse);
    // No card for the general revision either.
    h.nextDay();
    expect(await h.startRevision(), isNull);
  });

  test('from nothing to the 114 surahs', () async {
    for (final group in NumberGroup.all(6)) {
      expect((await load()).openGroup!.group, group);
      await h.learnNumbers(group);
    }
    expect((await load()).next, MasteryNextKind.comeBack);
    h.nextDay();
    expect((await h.numbers.start.confirm())!.items, hasLength(20));
    await h.confirmNumbers();
    final collection = await load();
    expect(collection.completedCount, 114);
    expect(collection.next, MasteryNextKind.done);
    expect(collection.openGroup, isNull);
  });
}
