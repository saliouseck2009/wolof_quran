import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../../core/reading/local_date.dart';
import '../../entities/quiz/mastery.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/progress/progress_rules.dart';
import '../../entities/quiz/progress/review_card.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../entities/quiz/surah_facts_catalog.dart';
import '../../repositories/quiz/mastery_repository.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/surah_facts_repository.dart';
import 'mastery_usecases.dart';
import 'numbers_usecases.dart';

enum SurahCollectionState { toDiscover, inProgress, completed }

/// What the player knows of one surah. It is won with its number, known by
/// heart; the rest is not needed for it.
class CollectedSurah extends Equatable {
  final int surah;
  final String name;

  /// Meaning of the name, when it has a clear one.
  final String? meaning;

  /// Where the player is with its number.
  final MasteryState number;

  /// Shown with its number, to learn it.
  final bool shown;

  /// A right answer about it was given in any game (a challenge, say).
  final bool met;

  /// The meaning of its name was found once.
  final bool meaningFound;

  /// When its medal was earned: the player knows all its verses.
  final DateTime? medalAt;

  const CollectedSurah({
    required this.surah,
    required this.name,
    required this.meaning,
    this.number = const MasteryState(),
    this.shown = false,
    this.met = false,
    this.meaningFound = false,
    this.medalAt,
  });

  /// Its number was typed right on another day than the one it was learned.
  /// It is never taken back.
  bool get completed => number.isConfirmed;

  SurahCollectionState get state => completed
      ? SurahCollectionState.completed
      : shown || met || number.isLearned
      ? SurahCollectionState.inProgress
      : SurahCollectionState.toDiscover;

  /// Right one way, right the other way, then confirmed.
  static const int steps = 3;

  int get stepsDone => completed ? steps : number.rightInRow;

  bool get meaningToFind => meaning != null && !meaningFound;

  @override
  List<Object?> get props => [
    surah,
    name,
    meaning,
    number,
    shown,
    met,
    meaningFound,
    medalAt,
  ];
}

/// The 114 surahs, in order, and how far their numbers are known.
class SurahCollection extends Equatable with MasteryWork {
  final List<CollectedSurah> surahs;
  final List<NumberGroupStatus> groups;
  final LocalDate today;

  const SurahCollection({
    required this.surahs,
    required this.groups,
    required this.today,
  });

  int _count(bool Function(MasteryState number) test) =>
      surahs.where((s) => test(s.number)).length;

  int get completedCount => surahs.where((s) => s.completed).length;

  @override
  int get total => surahs.length;

  @override
  int get learned => _count((n) => n.isLearned);

  @override
  int get confirmed => completedCount;

  @override
  int get toConfirm => _count((n) => n.canConfirm(today));

  @override
  int get toCheck => _count((n) => n.canCheck(today));

  /// A number known was missed in a check.
  bool get needsRefresh => surahs.any((s) => s.number.needsRefresh);

  /// The group to go on with: the one left in the middle of its questions,
  /// else one already read, else the first still to discover.
  NumberGroupStatus? get openGroup {
    NumberGroupStatus? first(bool Function(NumberGroupStatus group) test) =>
        groups.where(test).firstOrNull;
    return first((g) => g.inProgress) ??
        first((g) => g.stage == MasteryStepStage.toPractise) ??
        first((g) => g.stage == MasteryStepStage.toDiscover);
  }

  @override
  MasteryStepStage? get openStage => openGroup?.stage;

  NumberGroupStatus groupOf(int surah) =>
      groups.firstWhere((g) => g.group.contains(surah));

  bool get isEmpty =>
      surahs.every((s) => s.state == SurahCollectionState.toDiscover);

  CollectedSurah of(int surah) => surahs.firstWhere((s) => s.surah == surah);

  @override
  List<Object?> get props => [surahs, groups, today];
}

class LoadCollectionUseCase {
  final SurahFactsRepository _facts;
  final QuizProgressRepository _progress;
  final MasteryRepository _mastery;
  final QuizRulesRepository _rules;
  final QuizClock _clock;

  LoadCollectionUseCase(
    this._facts,
    this._progress,
    this._mastery,
    this._rules,
    this._clock,
  );

  /// Null when the `sourates` pack is not installed.
  Future<SurahCollection?> call() async {
    final catalog = await _facts.catalog();
    if (catalog == null) return null;
    final found = await _progress.correctKnowledgeKeys('sourate:');
    final medals = await _mastery.medals();
    final numbers = await _mastery.numbers();
    final running = {
      for (final session in await _progress.inProgressSessions(
        QuizSessionKind.masteryPractice,
      ))
        session.ref,
    };
    bool knows(int surah, SurahFactKind kind) =>
        found.contains(kind.key(surah).value);
    return SurahCollection(
      today: _clock.today(),
      surahs: [
        for (var surah = 1; surah <= SurahFactsCatalog.surahCount; surah++)
          CollectedSurah(
            surah: surah,
            name: catalog.names[surah] ?? '$surah',
            meaning: catalog.questionsOf(surah, SurahFactKind.meaning).isEmpty
                ? null
                : catalog.meanings[surah],
            number: numbers[surah]?.state ?? const MasteryState(),
            shown: numbers[surah]?.discovered ?? false,
            met: SurahFactKind.values.any((kind) => knows(surah, kind)),
            meaningFound: knows(surah, SurahFactKind.meaning),
            medalAt: medals[surah],
          ),
      ],
      groups: [
        for (final group in NumberGroup.all(
          (await _rules.rules()).mastery.numberGroup,
        ))
          NumberGroupStatus.of(group, numbers, running),
      ],
    );
  }
}

/// Resumes the training on the meanings of the names, or draws one: those
/// still to find first. From the page of a surah ([surah]), its own comes
/// first.
class StartCollectionUseCase {
  static const String general = 'entrainement';

  static String refOf(int? surah) => surah == null ? general : 's$surah';

  final SurahFactsRepository _facts;
  final LoadCollectionUseCase _load;
  final QuizRulesRepository _rules;
  final QuizProgressRepository _progress;
  final QuizClock _clock;
  final Random _random;
  final Uuid _uuid;

  StartCollectionUseCase(
    this._facts,
    this._load,
    this._rules,
    this._progress,
    this._clock, {
    Random? random,
    Uuid uuid = const Uuid(),
  }) : _random = random ?? Random(),
       _uuid = uuid;

  /// A mixed training waits to be resumed.
  Future<bool> hasTraining() async =>
      await _progress.inProgress(QuizSessionKind.collection, general) != null;

  Future<QuizSession> call({int? surah}) async {
    final catalog =
        await _facts.catalog() ?? (throw StateError('No sourates pack'));
    final ref = refOf(surah);
    final existing = await _progress.inProgress(
      QuizSessionKind.collection,
      ref,
    );
    if (existing != null) {
      final kept = await _withoutWithdrawn(existing, catalog);
      // From a surah's page, the training starts with that surah.
      final stale =
          surah != null &&
          (kept.position > 0 ||
              kept.queue.isEmpty ||
              surahFactOf(kept.items[kept.queue.first.itemIndex]).$1 != surah);
      if (kept.status == QuizSessionStatus.inProgress) {
        if (!stale) return kept;
        await _progress.abandon(kept.id);
      }
    }

    final named = [
      for (final entry in (await _load())!.surahs)
        if (entry.meaning != null) entry,
    ];
    List<CollectedSurah> shuffled({required bool found}) => [
      for (final entry in named)
        if (entry.meaningFound == found && entry.surah != surah) entry,
    ]..shuffle(_random);

    final rules = await _rules.rules();
    final items = [
      for (final entry in [
        ...named.where((s) => s.surah == surah),
        ...shuffled(found: false),
        ...shuffled(found: true),
      ].take(rules.collectionQuestionCount))
        () {
          final questions = catalog.questionsOf(
            entry.surah,
            SurahFactKind.meaning,
          );
          return surahItem(
            questions[_random.nextInt(questions.length)],
            random: _random,
          );
        }(),
    ];
    final now = _clock.nowUtc();
    return _progress.createSession(
      QuizSession(
        id: _uuid.v4(),
        kind: QuizSessionKind.collection,
        ref: ref,
        contentVersion: catalog.contentVersion,
        rules: ProgressRules.from(rules),
        params: QuizGameParams.collection,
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

  Future<QuizSession> _withoutWithdrawn(
    QuizSession session,
    SurahFactsCatalog catalog,
  ) async {
    final withdrawn = {
      for (final (i, entry) in session.queue.indexed)
        if (i >= session.position &&
            surahQuestionOf(session.items[entry.itemIndex], catalog) == null)
          entry.itemIndex,
    };
    if (withdrawn.isEmpty) return session;
    return await _progress.removeItems(session.id, withdrawn) ?? session;
  }
}

/// The question an item was made from, null once withdrawn.
SurahQuestion? surahQuestionOf(QuizItem item, SurahFactsCatalog catalog) {
  final (surah, kind) = surahFactOf(item);
  for (final question in catalog.questionsOf(surah, kind)) {
    if (question.id == item.questionId) return question;
  }
  return null;
}

/// The surah and fact an item is about.
(int, SurahFactKind) surahFactOf(QuizItem item) => (
  int.parse(item.context['surah']!),
  SurahFactKind.values.byName(item.context['fact']!),
);

QuizItem surahItem(
  SurahQuestion question, {
  required Random random,
  bool reformulated = false,
}) => QuizItem(
  questionId: question.id,
  knowledgeKey: question.kind.key(question.surah),
  game: 'sourates',
  reformulated: reformulated,
  question: question.question,
  choices: [...question.choices]..shuffle(random),
  explanation: question.explanation,
  link: question.link,
  hint: null,
  context: {
    'surah': '${question.surah}',
    'fact': question.kind.name,
    'names_surah': '${question.namesSurah}',
  },
);

/// A general question as frozen in a game: no surah to show with it.
QuizItem generalSurahItem(GeneralSurahFact fact, {required Random random}) =>
    QuizItem(
      questionId: fact.id,
      knowledgeKey: fact.key,
      game: 'sourates',
      reformulated: false,
      question: fact.question,
      choices: [...fact.choices]..shuffle(random),
      explanation: fact.explanation,
      link: fact.link,
      hint: null,
    );

/// The revision of a surah fact: the other wording when there is one (the
/// meaning), else the same question with its answers shuffled. Null when
/// it was withdrawn.
QuizItem? surahReviewItem(
  ReviewCard card,
  SurahFactsCatalog catalog,
  Random random,
) {
  for (final fact in catalog.general) {
    if (fact.key == card.key) return generalSurahItem(fact, random: random);
  }
  for (var surah = 1; surah <= SurahFactsCatalog.surahCount; surah++) {
    for (final kind in SurahFactKind.values) {
      if (kind.key(surah) != card.key) continue;
      final questions = catalog.questionsOf(surah, kind);
      if (questions.isEmpty) return null;
      final question = questions.firstWhere(
        (q) => q.id != card.lastQuestionId,
        orElse: () => questions.first,
      );
      return surahItem(
        question,
        random: random,
        reformulated:
            card.lastQuestionId != null && question.id != card.lastQuestionId,
      );
    }
  }
  return null;
}
