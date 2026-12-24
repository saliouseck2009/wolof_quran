import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:quran/quran.dart' as quran;
import 'package:uuid/uuid.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../../core/reading/local_date.dart';
import '../../entities/quiz/epreuve_catalog.dart';
import '../../entities/quiz/mastery.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/progress/knowledge_key.dart';
import '../../entities/quiz/progress/progress_rules.dart';
import '../../entities/quiz/quiz_rules.dart';
import '../../entities/quiz/quiz_texts.dart';
import '../../entities/quiz/quiz_verse.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/epreuve_repository.dart';
import '../../repositories/quiz/mastery_repository.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/quiz_texts_repository.dart';
import '../../repositories/quiz/surah_facts_repository.dart';
import 'quiz_game_usecases.dart';

/// What the path reads in the content.
class MasteryContent {
  final String contentVersion;
  final MasteryPlan plan;
  final MasteryGenerator generator;
  final QuizRules rules;

  MasteryContent({
    required this.contentVersion,
    required MasteryCatalog catalog,
    required this.rules,
  }) : plan = MasteryPlan(catalog, rules.mastery),
       generator = MasteryGenerator(catalog, rules.mastery);

  MasteryCatalog get catalog => plan.catalog;

  MasteryStep stepOf(int surah, int ayah) =>
      plan.stepsOf(surah).firstWhere((step) => step.verses.contains(ayah));
}

/// Keeps the content once read: the surahs are read as they are needed.
class LoadMasteryContentUseCase {
  final EpreuveRepository _epreuve;
  final QuizRulesRepository _rules;

  LoadMasteryContentUseCase(this._epreuve, this._rules);

  EpreuveCatalog? _source;
  MasteryContent? _content;

  Future<MasteryContent> call() async {
    final source = await _epreuve.catalog();
    final rules = await _rules.rules();
    final current = _content;
    if (current != null &&
        identical(source, _source) &&
        current.rules.mastery == rules.mastery) {
      return current;
    }
    _source = source;
    return _content = MasteryContent(
      contentVersion: source.contentVersion,
      catalog: MasteryCatalog(
        translation: source.translations,
        isolatedLetters: source.isolatedLetters,
      ),
      rules: rules,
    );
  }
}

/// Where the player is with one step.
enum MasteryStepStage {
  /// A verse was not shown yet.
  toDiscover,
  toPractise,

  /// Every verse is learned, not all are confirmed.
  toConfirm,
  confirmed,
}

class MasteryStepStatus extends Equatable {
  final MasteryStep step;
  final MasteryStepStage stage;

  /// Verses learned, confirmed or not.
  final int learned;

  /// A game of this step waits to be resumed.
  final bool inProgress;

  const MasteryStepStatus({
    required this.step,
    required this.stage,
    required this.learned,
    required this.inProgress,
  });

  @override
  List<Object?> get props => [step, stage, learned, inProgress];
}

/// What to do next in a surah.
enum MasteryNextKind { discover, practise, confirm, check, comeBack, done }

/// Things to know, and what waits today.
mixin MasteryWork {
  /// Things to know, those learned, those confirmed.
  int get total;
  int get learned;
  int get confirmed;

  /// To confirm today, and confirmed ones to check today.
  int get toConfirm;
  int get toCheck;

  /// Where the player is with the part to go on with; null once everything
  /// is learned.
  MasteryStepStage? get openStage;

  /// What waits since a day before goes first.
  MasteryNextKind get next {
    if (toConfirm > 0) return MasteryNextKind.confirm;
    if (toCheck > 0) return MasteryNextKind.check;
    return switch (openStage) {
      null =>
        confirmed < total ? MasteryNextKind.comeBack : MasteryNextKind.done,
      MasteryStepStage.toDiscover => MasteryNextKind.discover,
      _ => MasteryNextKind.practise,
    };
  }
}

/// The path of one surah.
class MasteryOverview extends Equatable with MasteryWork {
  final int surah;
  final String name;
  final int verseCount;
  final List<MasteryStepStatus> steps;

  @override
  final int total;
  @override
  final int learned;
  @override
  final int confirmed;
  @override
  final int toConfirm;
  @override
  final int toCheck;

  /// A confirmed verse was missed in a check: « à rafraîchir ».
  final bool needsRefresh;
  final DateTime? medalAt;

  /// From the day its first verse was shown to the day of the medal, both
  /// counted; null without a medal.
  final int? daysToMedal;

  /// The last answer or verse shown; null when not started.
  final DateTime? updatedAt;

  const MasteryOverview({
    required this.surah,
    required this.name,
    required this.verseCount,
    required this.steps,
    required this.total,
    required this.learned,
    required this.confirmed,
    required this.toConfirm,
    required this.toCheck,
    required this.needsRefresh,
    required this.medalAt,
    required this.daysToMedal,
    required this.updatedAt,
  });

  bool get started => updatedAt != null;

  /// The first step not learned yet.
  MasteryStepStatus? get openStep {
    for (final step in steps) {
      if (step.stage == MasteryStepStage.toDiscover ||
          step.stage == MasteryStepStage.toPractise) {
        return step;
      }
    }
    return null;
  }

  @override
  MasteryStepStage? get openStage => openStep?.stage;

  @override
  List<Object?> get props => [
    surah,
    name,
    verseCount,
    steps,
    total,
    learned,
    confirmed,
    toConfirm,
    toCheck,
    needsRefresh,
    medalAt,
    daysToMedal,
    updatedAt,
  ];
}

/// The surahs the player works on.
class MasteryProgress extends Equatable {
  /// The surahs started, the one played last first.
  final List<MasteryOverview> started;

  /// The advised surah when none is started: from An-Nas up, the first
  /// without its medal. Null once all are earned.
  final int? suggested;
  final String? suggestedName;

  const MasteryProgress({
    required this.started,
    required this.suggested,
    required this.suggestedName,
  });

  /// The surah to go on with: something waits today, else the one being
  /// learned, else the one to confirm tomorrow.
  MasteryOverview? get current {
    MasteryOverview? first(bool Function(MasteryOverview surah) test) =>
        started.where(test).firstOrNull;
    return first((s) => s.toConfirm > 0 || s.toCheck > 0) ??
        first((s) => s.openStep != null) ??
        first((s) => s.next == MasteryNextKind.comeBack);
  }

  @override
  List<Object?> get props => [started, suggested, suggestedName];
}

class LoadMasteryUseCase {
  final LoadMasteryContentUseCase _content;
  final SurahFactsRepository _facts;
  final MasteryRepository _mastery;
  final QuizProgressRepository _progress;
  final QuizClock _clock;

  LoadMasteryUseCase(
    this._content,
    this._facts,
    this._mastery,
    this._progress,
    this._clock,
  );

  static MasteryOverview overviewOf({
    required MasteryPlan plan,
    required int surah,
    required String name,
    required Map<int, MasteryRecord> records,
    required Set<String> running,
    required DateTime? medalAt,
    required LocalDate today,
  }) {
    final verses = plan.catalog.versesOf(surah);
    MasteryState state(int ayah) =>
        records[ayah]?.state ?? const MasteryState();
    int count(bool Function(MasteryState state) test) =>
        verses.where((ayah) => test(state(ayah))).length;
    return MasteryOverview(
      surah: surah,
      name: name,
      verseCount: plan.catalog.verseCount(surah),
      total: verses.length,
      learned: count((s) => s.isLearned),
      confirmed: count((s) => s.isConfirmed),
      toConfirm: count((s) => s.canConfirm(today)),
      toCheck: count((s) => s.canCheck(today)),
      needsRefresh: verses.any((ayah) => state(ayah).needsRefresh),
      medalAt: medalAt,
      daysToMedal: medalAt == null
          ? null
          : _daysTo(medalAt, [
              for (final record in records.values) ?record.discoveredAt,
            ]),
      updatedAt: [for (final record in records.values) record.updatedAt]
          .fold<DateTime?>(
            null,
            (last, at) => last == null || at.isAfter(last) ? at : last,
          ),
      steps: [
        for (final step in plan.stepsOf(surah))
          MasteryStepStatus(
            step: step,
            learned: step.verses.where((v) => state(v).isLearned).length,
            inProgress: running.contains(StartMasteryUseCase.stepRef(step)),
            stage: step.verses.every((v) => state(v).isConfirmed)
                ? MasteryStepStage.confirmed
                : step.verses.every((v) => state(v).isLearned)
                ? MasteryStepStage.toConfirm
                : step.verses.every((v) => records[v]?.discovered ?? false)
                ? MasteryStepStage.toPractise
                : MasteryStepStage.toDiscover,
          ),
      ],
    );
  }

  static int _daysTo(DateTime medalAt, List<DateTime> discovered) {
    final earned = LocalDate.fromDateTime(medalAt);
    final first = [
      earned,
      for (final at in discovered) LocalDate.fromDateTime(at),
    ].reduce((a, b) => b.isBefore(a) ? b : a);
    return first.daysUntil(earned) + 1;
  }

  Future<String> nameOf(int surah) async =>
      (await _facts.catalog())?.names[surah] ?? quran.getSurahName(surah);

  Future<Set<String>> _running() async => {
    for (final session in await _progress.inProgressSessions(
      QuizSessionKind.masteryPractice,
    ))
      session.ref,
  };

  /// The path of [surah].
  Future<MasteryOverview> call(int surah) async => overviewOf(
    plan: (await _content()).plan,
    surah: surah,
    name: await nameOf(surah),
    records: await _mastery.verses(surah),
    running: await _running(),
    medalAt: (await _mastery.medals())[surah],
    today: _clock.today(),
  );

  /// The paths of [surahs], in the same order; of every surah started when
  /// null.
  Future<List<MasteryOverview>> several([Iterable<int>? surahs]) async {
    final plan = (await _content()).plan;
    final medals = await _mastery.medals();
    final running = await _running();
    final records = await _mastery.allVerses();
    // Read once: each call looks at the installed content again.
    final facts = await _facts.catalog();
    return [
      for (final surah in surahs ?? records.keys)
        overviewOf(
          plan: plan,
          surah: surah,
          name: facts?.names[surah] ?? quran.getSurahName(surah),
          records: records[surah] ?? const {},
          running: running,
          medalAt: medals[surah],
          today: _clock.today(),
        ),
    ];
  }

  /// Every surah started, and the one advised next. Those of [without] are
  /// followed elsewhere.
  Future<MasteryProgress> all({List<int> without = const []}) async {
    final started = [
      for (final path in await several())
        if (!without.contains(path.surah)) path,
    ]..sort((a, b) => b.updatedAt!.compareTo(a.updatedAt!));
    final medals = await _mastery.medals();
    final suggested = suggestedAfter(null, {...medals.keys, ...without});
    return MasteryProgress(
      started: started,
      suggested: suggested,
      suggestedName: suggested == null ? null : await nameOf(suggested),
    );
  }

  /// The surah advised after [surah]: the first one before it without a
  /// medal, then back from An-Nas. Null when every medal is earned.
  static int? suggestedAfter(int? surah, Set<int> medals) {
    const count = MasteryCatalog.surahCount;
    for (var away = 1; away <= count; away++) {
      final next = ((surah ?? count + 1) - away - 1) % count + 1;
      if (next != surah && !medals.contains(next)) return next;
    }
    return null;
  }

  Future<int?> nextAfter(int surah) async =>
      suggestedAfter(surah, (await _mastery.medals()).keys.toSet());
}

/// Makes the questions of the path from the texts.
class MasteryItems {
  final LoadMasteryContentUseCase _content;
  final QuizTextsRepository _texts;
  final Random _random;

  MasteryItems(this._content, this._texts, {Random? random})
    : _random = random ?? Random();

  /// The question about the verse [ayah] of [surah] asked in [direction],
  /// with new choices at each call.
  Future<QuizItem> verse(
    int surah,
    int ayah,
    MasteryDirection direction,
  ) async {
    final content = await _content();
    final question = content.generator.question(
      content.stepOf(surah, ayah),
      ayah,
      direction,
      _random,
    );
    final texts = await _texts.texts();
    final forward = direction == MasteryDirection.forward;
    final translation = content.catalog.translation;
    final refs = [...question.refs]..shuffle(_random);
    return QuizItem(
      questionId: 'verset:$surah:$ayah:${direction.id}',
      knowledgeKey: KnowledgeKey.verse(surah, ayah),
      game: 'maitrise',
      reformulated: false,
      question: texts.of(
        forward
            ? QuizTextKeys.epreuveTraductionQuestion
            : QuizTextKeys.epreuveVersetQuestion,
      ),
      choices: [
        for (final ref in refs)
          QuizChoice(
            text: forward ? translation[ref]! : MasteryCatalog.arabicOf(ref),
            correct: ref == question.refs.first,
          ),
      ],
      explanation: translation['$surah:$ayah']!,
      link: QuizVerseRange(surah: surah, ayah: ayah, ayahEnd: ayah),
      hint: null,
      context: {'format': direction.id, 'refs': refs.join(',')},
    );
  }
}

/// Opens the games of the path, of verses or of numbers.
class MasterySessions {
  final QuizProgressRepository _progress;
  final QuizClock _clock;
  final Uuid _uuid;

  MasterySessions(this._progress, this._clock, {Uuid uuid = const Uuid()})
    : _uuid = uuid;

  /// Resumes the game of [stage] about [ref], or starts one with what
  /// [questions] gives; null when it gives none. [medalKeys] are the keys
  /// to confirm for the medal.
  Future<QuizSession?> start(
    MasteryStage stage,
    String ref,
    Future<
      ({
        String contentVersion,
        QuizRules rules,
        List<QuizItem> items,
        List<String>? medalKeys,
      })
    >
    Function()
    questions,
  ) async {
    final kind = QuizSessionKind.ofMastery(stage);
    final existing = await _progress.inProgress(kind, ref);
    if (existing != null) return existing;

    final (:contentVersion, :rules, :items, :medalKeys) = await questions();
    if (items.isEmpty) return null;
    final now = _clock.nowUtc();
    return _progress.createSession(
      QuizSession(
        id: _uuid.v4(),
        kind: kind,
        ref: ref,
        contentVersion: contentVersion,
        rules: ProgressRules.from(rules),
        params: QuizGameParams.mastery,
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
        context: {
          'check_days': rules.mastery.checkDays,
          'medal_keys': ?medalKeys,
        },
      ),
    );
  }
}

/// Starts or resumes a game of the path. Null when there is nothing to ask.
class StartMasteryUseCase {
  final LoadMasteryContentUseCase _content;
  final MasteryItems _items;
  final MasteryRepository _mastery;
  final QuizClock _clock;
  final MasterySessions _sessions;
  final Random _random;

  StartMasteryUseCase(
    this._content,
    this._items,
    this._mastery,
    QuizProgressRepository progress,
    this._clock, {
    Random? random,
  }) : _sessions = MasterySessions(progress, _clock),
       _random = random ?? Random();

  /// `verset:67:1-7`.
  static String stepRef(MasteryStep step) =>
      'verset:${step.surah}:${step.start}-${step.end}';

  /// `verset:67`.
  static String surahRef(int surah) => 'verset:$surah';

  /// The surah a game of verses is about.
  static int surahOf(String ref) => int.parse(ref.split(':')[1]);

  Future<QuizSession?> practice(MasteryStep step) => _start(
    MasteryStage.practice,
    stepRef(step),
    step.surah,
    (states, today, rules) =>
        MasterySeries.practice(step.verses, states, _random),
  );

  Future<QuizSession?> confirm(int surah) => _start(
    MasteryStage.confirmation,
    surahRef(surah),
    surah,
    (states, today, rules) => MasterySeries.confirmation(
      states,
      today,
      _random,
      max: rules.confirmationMax,
    ),
  );

  Future<QuizSession?> check(int surah) => _start(
    MasteryStage.upkeep,
    surahRef(surah),
    surah,
    (states, today, rules) =>
        MasterySeries.upkeep(states, today, _random, max: rules.checkMax),
  );

  Future<QuizSession?> _start(
    MasteryStage stage,
    String ref,
    int surah,
    List<MasteryAsk> Function(
      Map<int, MasteryState> states,
      LocalDate today,
      MasteryRules rules,
    )
    asksOf,
  ) => _sessions.start(stage, ref, () async {
    final content = await _content();
    final verses = content.catalog.versesOf(surah);
    final records = await _mastery.verses(surah);
    final asks = asksOf(
      // A verse no longer asked since the content changed is left out.
      {
        for (final ayah in verses)
          if (records[ayah] case final record?) ayah: record.state,
      },
      _clock.today(),
      content.rules.mastery,
    );
    return (
      contentVersion: content.contentVersion,
      rules: content.rules,
      items: [
        for (final ask in asks)
          await _items.verse(surah, ask.id, ask.direction),
      ],
      medalKeys: stage == MasteryStage.confirmation
          ? [for (final ayah in verses) KnowledgeKey.verse(surah, ayah).value]
          : null,
    );
  });
}

/// Records an answer of the path. In an exercise, what is not learned yet
/// comes back at the end of the game, with other choices.
abstract class RecordMasteryAnswerUseCase extends RecordAnswerUseCase {
  final QuizProgressRepository _progress;
  final QuizClock _clock;

  RecordMasteryAnswerUseCase(this._progress, this._clock)
    : super(_progress, _clock);

  /// Where the player is with what [item] asks.
  Future<MasteryState?> stateOf(QuizItem item);

  /// What [item] asks, in [direction] and with new choices.
  Future<QuizItem> ask(QuizItem item, MasteryDirection direction);

  @override
  Future<({QuizItem? ifRight, QuizItem? ifWrong})> followUps(
    String sessionId,
    QueueEntry entry,
  ) async {
    const none = (ifRight: null, ifWrong: null);
    final session = await _progress.session(sessionId);
    if (session == null || session.kind.masteryStage != MasteryStage.practice) {
      return none;
    }
    final item = session.items[entry.itemIndex];
    final state = await stateOf(item) ?? const MasteryState();

    Future<QuizItem?> after({required bool right}) async {
      final next = MasterySeries.followUp(
        item.link.ayah,
        state.answered(
          MasteryStage.practice,
          direction: MasteryDirection.fromId(item.context['format']!),
          right: right,
          today: _clock.today(),
          checkDays: const [],
        ),
      );
      return next == null ? null : ask(item, next.direction);
    }

    return (
      ifRight: await after(right: true),
      ifWrong: await after(right: false),
    );
  }
}

/// Records an answer about a verse.
class RecordVerseAnswerUseCase extends RecordMasteryAnswerUseCase {
  final MasteryItems _items;
  final MasteryRepository _mastery;

  RecordVerseAnswerUseCase(
    super.progress,
    super.clock,
    this._items,
    this._mastery,
  );

  @override
  Future<MasteryState?> stateOf(QuizItem item) async =>
      (await _mastery.verses(item.link.surah))[item.link.ayah]?.state;

  @override
  Future<QuizItem> ask(QuizItem item, MasteryDirection direction) =>
      _items.verse(item.link.surah, item.link.ayah, direction);
}
