import 'dart:math';

import 'package:equatable/equatable.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../entities/quiz/mastery.dart';
import '../../entities/quiz/progress/knowledge_key.dart';
import '../../entities/quiz/quiz_texts.dart';
import '../../entities/quiz/quiz_verse.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../entities/quiz/surah_facts_catalog.dart';
import '../../repositories/quiz/mastery_repository.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/quiz_texts_repository.dart';
import '../../repositories/quiz/surah_facts_repository.dart';
import 'mastery_usecases.dart';

/// Surahs that follow each other, learned together with their numbers.
class NumberGroup extends Equatable {
  final int start;
  final int end;

  const NumberGroup(this.start, this.end);

  /// The 114 surahs by groups of [size].
  static List<NumberGroup> all(int size) => [
    for (var start = 1; start <= SurahFactsCatalog.surahCount; start += size)
      NumberGroup(start, min(start + size - 1, SurahFactsCatalog.surahCount)),
  ];

  List<int> get surahs => [for (var n = start; n <= end; n++) n];

  int get length => end - start + 1;

  bool contains(int surah) => surah >= start && surah <= end;

  @override
  List<Object?> get props => [start, end];
}

class NumberGroupStatus extends Equatable {
  final NumberGroup group;
  final MasteryStepStage stage;

  /// Numbers learned, confirmed or not.
  final int learned;

  /// Its questions wait to be resumed.
  final bool inProgress;

  const NumberGroupStatus({
    required this.group,
    required this.stage,
    required this.learned,
    required this.inProgress,
  });

  /// [running]: the refs of the exercises in progress.
  factory NumberGroupStatus.of(
    NumberGroup group,
    Map<int, MasteryRecord> records,
    Set<String> running,
  ) {
    bool every(bool Function(MasteryRecord record) test) => group.surahs.every(
      (surah) => switch (records[surah]) {
        final record? => test(record),
        null => false,
      },
    );
    return NumberGroupStatus(
      group: group,
      learned: group.surahs
          .where((surah) => records[surah]?.state.isLearned ?? false)
          .length,
      inProgress: running.contains(StartNumbersUseCase.groupRef(group)),
      stage: every((r) => r.state.isConfirmed)
          ? MasteryStepStage.confirmed
          : every((r) => r.state.isLearned)
          ? MasteryStepStage.toConfirm
          : every((r) => r.discovered)
          ? MasteryStepStage.toPractise
          : MasteryStepStage.toDiscover,
    );
  }

  @override
  List<Object?> get props => [group, stage, learned, inProgress];
}

/// Makes the questions about the numbers of the surahs.
class NumberItems {
  final SurahFactsRepository _facts;
  final QuizTextsRepository _texts;
  final Random _random;

  NumberItems(this._facts, this._texts, {Random? random})
    : _random = random ?? Random();

  static const int _choices = 4;

  /// Id and mark of a question whose answer is typed.
  static const String _typed = 'saisie';

  /// The wrong answers are at most this far: knowing about where a surah
  /// is does not give its number.
  static const int _reach = 4;

  Future<Map<int, String>> _names() async =>
      (await _facts.catalog() ?? (throw StateError('No sourates pack'))).names;

  QuizItem _item(
    int surah, {
    required String id,
    required String question,
    required String name,
    required List<QuizChoice> choices,
    required Map<String, String> context,
  }) => QuizItem(
    questionId: 'numero:$surah:$id',
    knowledgeKey: KnowledgeKey.surahNumber(surah),
    game: 'sourates',
    reformulated: false,
    question: question,
    choices: choices,
    explanation: name,
    link: QuizVerseRange(surah: surah, ayah: 1, ayahEnd: 1),
    hint: null,
    context: context,
  );

  /// The number of [surah] from its name, or its name from its number,
  /// among its neighbours.
  Future<QuizItem> choose(int surah, MasteryDirection direction) async {
    final names = await _names();
    final texts = await _texts.texts();
    final forward = direction == MasteryDirection.forward;
    final near = [
      for (var n = surah - _reach; n <= surah + _reach; n++)
        if (n != surah && n >= 1 && n <= SurahFactsCatalog.surahCount) n,
    ]..shuffle(_random);
    final refs = [surah, ...near.take(_choices - 1)]..shuffle(_random);
    return _item(
      surah,
      id: direction.id,
      name: names[surah]!,
      question: forward
          ? texts.of(QuizTextKeys.numerosQuestionNumero, {
              'sourate': names[surah]!,
            })
          : texts.of(QuizTextKeys.numerosQuestionNom, {'n': surah}),
      choices: [
        for (final n in refs)
          QuizChoice(text: forward ? '$n' : names[n]!, correct: n == surah),
      ],
      context: {'format': direction.id, 'refs': refs.join(',')},
    );
  }

  /// The number of [surah], to type: every number is a choice, in order.
  Future<QuizItem> type(int surah) async {
    final name = (await _names())[surah]!;
    return _item(
      surah,
      id: _typed,
      name: name,
      question: (await _texts.texts()).of(QuizTextKeys.numerosQuestionNumero, {
        'sourate': name,
      }),
      choices: [
        for (var n = 1; n <= SurahFactsCatalog.surahCount; n++)
          QuizChoice(text: '$n', correct: n == surah),
      ],
      context: {'format': MasteryDirection.forward.id, _typed: 'numero'},
    );
  }

  /// The answer to [item] is typed, not chosen.
  static bool isTyped(QuizItem item) => item.context.containsKey(_typed);

  /// The surah that the choice [index] of [item] stands for.
  static int surahOf(QuizItem item, int index) => isTyped(item)
      ? index + 1
      : int.parse(item.context['refs']!.split(',')[index]);
}

/// Starts or resumes a game about the numbers. Null when there is nothing
/// to ask.
class StartNumbersUseCase {
  final SurahFactsRepository _facts;
  final QuizRulesRepository _rules;
  final NumberItems _items;
  final MasteryRepository _mastery;
  final QuizClock _clock;
  final MasterySessions _sessions;
  final Random _random;

  StartNumbersUseCase(
    this._facts,
    this._rules,
    this._items,
    this._mastery,
    QuizProgressRepository progress,
    this._clock, {
    Random? random,
  }) : _sessions = MasterySessions(progress, _clock),
       _random = random ?? Random();

  /// Confirmations and checks: they mix all the groups.
  static const String allRef = 'numero';

  /// `numero:1-6`.
  static String groupRef(NumberGroup group) =>
      '$allRef:${group.start}-${group.end}';

  /// The group an exercise is about, null for the other games.
  static NumberGroup? groupOf(String ref) {
    if (!ref.startsWith('$allRef:')) return null;
    final [start, end] = ref
        .substring(allRef.length + 1)
        .split('-')
        .map(int.parse)
        .toList();
    return NumberGroup(start, end);
  }

  Future<Map<int, MasteryState>> _states() async => {
    for (final MapEntry(:key, :value) in (await _mastery.numbers()).entries)
      key: value.state,
  };

  Future<QuizSession?> _start(
    MasteryStage stage,
    String ref,
    Future<List<QuizItem>> Function() items,
  ) => _sessions.start(
    stage,
    ref,
    () async => (
      contentVersion: (await _facts.catalog())!.contentVersion,
      rules: await _rules.rules(),
      items: await items(),
      medalKeys: null,
    ),
  );

  /// Both ways, among neighbours, until each number is learned.
  Future<QuizSession?> practice(
    NumberGroup group,
  ) => _start(MasteryStage.practice, groupRef(group), () async {
    final asks = MasterySeries.practice(group.surahs, await _states(), _random);
    return [for (final ask in asks) await _items.choose(ask.id, ask.direction)];
  });

  /// The numbers learned before today, typed from memory.
  Future<QuizSession?> confirm() =>
      _start(MasteryStage.confirmation, allRef, () async {
        final asks = MasterySeries.confirmation(
          await _states(),
          _clock.today(),
          _random,
          max: (await _rules.rules()).mastery.confirmationMax,
        );
        return [for (final ask in asks) await _items.type(ask.id)];
      });

  Future<QuizSession?> check() => _start(MasteryStage.upkeep, allRef, () async {
    final asks = MasterySeries.upkeep(
      await _states(),
      _clock.today(),
      _random,
      max: (await _rules.rules()).mastery.checkMax,
    );
    return [for (final ask in asks) await _items.type(ask.id)];
  });
}

/// Records an answer about a number.
class RecordNumberAnswerUseCase extends RecordMasteryAnswerUseCase {
  final NumberItems _items;
  final MasteryRepository _mastery;

  RecordNumberAnswerUseCase(
    super.progress,
    super.clock,
    this._items,
    this._mastery,
  );

  @override
  Future<MasteryState?> stateOf(QuizItem item) async =>
      (await _mastery.numbers())[item.link.surah]?.state;

  @override
  Future<QuizItem> ask(QuizItem item, MasteryDirection direction) =>
      _items.choose(item.link.surah, direction);
}
