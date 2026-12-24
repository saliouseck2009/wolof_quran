// Acceptance tests of the badges (BRIEF-PHASE-6.md, section 8), on the real
// content. Make them pass by fixing the code, never by weakening one.
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:wolof_quran/data/models/quiz/quiz_rules_model.dart';
import 'package:wolof_quran/data/repositories/quiz/badge_repository_impl.dart';
import 'package:wolof_quran/data/repositories/quiz/performance_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_badge.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_rules_repository.dart';
import 'package:wolof_quran/domain/usecases/quiz/badge_usecases.dart';

import '../../support/quiz/performance_seed.dart';
import '../../support/quiz/quiz_game_harness.dart';

const _games = {'collection', 'defi', 'duel'};

void main() {
  late QuizGameHarness h;

  Future<void> create({Set<String> games = _games}) async {
    h = await QuizGameHarness.create(
      packIds: ['regles', 'textes', 'recits', 'sourates'],
      enabledGames: games,
    );
    addTearDown(h.dispose);
  }

  Future<BadgeProgress?> progress(QuizBadge badge) async =>
      (await h.performance.badges()).where((b) => b.badge == badge).firstOrNull;

  /// [below] leaves the badge to win, [at] earns it.
  Future<void> threshold(
    QuizBadge badge, {
    required Future<void> Function() below,
    required Future<void> Function() at,
    required (int, int) shown,
  }) async {
    await below();
    final before = (await progress(badge))!;
    expect(before.earned, isFalse);
    expect((before.current, before.target), shown);
    expect(await h.performance.badges.toAnnounce(), isEmpty);
    await at();
    expect((await progress(badge))!.earned, isTrue);
    expect(
      [for (final b in await h.performance.badges.toAnnounce()) b.badge],
      [badge],
    );
  }

  LocalDate day(int back) => h.clock.today().addDays(-back);

  test('Une semaine: 6 days, then 7', () async {
    await create();
    await threshold(
      QuizBadge.oneWeek,
      below: () async {
        for (var i = 0; i < 6; i++) {
          await h.seedDay(day(i));
        }
      },
      at: () => h.seedDay(day(6)),
      shown: (6, 7),
    );
  });

  test('Une semaine: a grace day keeps the streak without counting', () async {
    await create();
    // Seven days with one missed in the middle: six days of practice.
    for (final i in [0, 1, 2, 4, 5, 6]) {
      await h.seedDay(day(i));
    }
    expect((await progress(QuizBadge.oneWeek))!.earned, isFalse);
    await h.seedDay(day(7));
    expect((await progress(QuizBadge.oneWeek))!.earned, isTrue);
  });

  test('Défi réussi: 10, then 11, with three lives only', () async {
    await create();
    await threshold(
      QuizBadge.challenge,
      below: () async {
        await h.seedChallenge(10);
        await h.seedChallenge(30, mode: 'sans_faute');
      },
      at: () => h.seedChallenge(11),
      shown: (10, 11),
    );
  });

  test('Mémoire solide: 19 mastered cards, then 20', () async {
    await create();
    await threshold(
      QuizBadge.memory,
      below: () async {
        await h.seedCards(19);
        await h.seedCards(5, mastered: false, from: 100);
      },
      at: () => h.seedCards(1, from: 19),
      shown: (19, 20),
    );
  });

  test(
    'Un mois: 14 days in 30, then 15; the grace days do not count',
    () async {
      await create();
      await threshold(
        QuizBadge.oneMonth,
        below: () async {
          // Every other day: 14 days in the last 30, and one on day 31.
          for (var i = 0; i < 28; i += 2) {
            await h.seedDay(day(i));
          }
          await h.seedDay(day(30));
        },
        at: () => h.seedDay(day(29)),
        shown: (14, 15),
      );
    },
  );

  test('Un mois: a good month long ago counts', () async {
    await create();
    for (var i = 0; i < 30; i += 2) {
      await h.seedDay(day(900 + i));
    }
    expect((await progress(QuizBadge.oneMonth))!.earned, isTrue);
  });

  test('Demi-collection: 56 surahs, then 57', () async {
    await create();
    await threshold(
      QuizBadge.halfCollection,
      below: () => h.seedSurahs(1, 56),
      at: () => h.seedSurahs(57, 57),
      shown: (56, 57),
    );
  });

  test('Collection complète: 113 surahs, then 114', () async {
    await create();
    await threshold(
      QuizBadge.fullCollection,
      below: () async {
        await h.seedSurahs(1, 113);
        // The half came before it.
        final half = await h.performance.badges.toAnnounce();
        expect([for (final b in half) b.badge], [QuizBadge.halfCollection]);
        await h.performance.badges.markAnnounced(half);
      },
      at: () => h.seedSurahs(114, 114),
      shown: (113, 114),
    );
  });

  test('Champion du duel: 4 won, then 5', () async {
    await create();
    await threshold(
      QuizBadge.duelChampion,
      below: () async {
        for (var i = 0; i < 4; i++) {
          await h.seedDuel(scores: (30, 10));
        }
        await h.seedDuel(scores: (10, 30));
        await h.seedDuel(scores: (30, 30));
      },
      at: () => h.seedDuel(scores: (15, 10)),
      shown: (4, 5),
    );
  });

  test('announced once', () async {
    await create();
    await h.seedCards(20);
    final toAnnounce = await h.performance.badges.toAnnounce();
    expect(toAnnounce, hasLength(1));
    await h.performance.badges.markAnnounced(toAnnounce);
    expect(await h.performance.badges.toAnnounce(), isEmpty);
    expect((await progress(QuizBadge.memory))!.earned, isTrue);
  });

  test('kept when a mastered card is missed', () async {
    await create();
    await h.seedCards(20);
    final earnedAt = (await progress(QuizBadge.memory))!.earnedAt;
    await h.database.db.update(QuizSchema.reviewCards, {'mastered': 0});
    h.nextDay();
    final after = (await progress(QuizBadge.memory))!;
    expect(after.earned, isTrue);
    expect(after.earnedAt, earnedAt);
    expect(after.current, 20, reason: 'an earned badge reads as complete');
  });

  test('a game switched off hides its badge, which comes back', () async {
    await create(games: {});
    await h.seedDuel(scores: (30, 10));
    for (var i = 0; i < 5; i++) {
      await h.seedDuel(scores: (30, 10));
      await h.seedChallenge(12);
    }
    expect(
      [for (final b in await h.performance.badges()) b.badge],
      [QuizBadge.oneWeek, QuizBadge.memory, QuizBadge.oneMonth],
    );
    expect(await h.performance.badges.toAnnounce(), isEmpty);
    expect(await h.database.db.query(QuizSchema.badges), isEmpty);
  });

  test('the reset keeps the two badges of the days of practice', () async {
    await create();
    for (var i = 0; i < 15; i++) {
      await h.seedDay(day(i));
    }
    await h.seedCards(20);
    await h.seedChallenge(11);
    await h.performance.badges.markAnnounced(
      await h.performance.badges.toAnnounce(),
    );
    await h.services.resetQuiz();
    expect(
      {
        for (final b in await h.performance.badges())
          if (b.earned) b.badge,
      },
      {QuizBadge.oneWeek, QuizBadge.oneMonth},
    );
    expect(await h.performance.badges.toAnnounce(), isEmpty);
  });

  test('the thresholds come from the rules, absurd values are ignored', () {
    BadgeRules read(Object? badges) =>
        QuizRulesModel.fromJson({'badges': badges}).badges;
    expect(read(null), const BadgeRules());
    expect(
      read({
        'une_semaine': 0,
        'defi_reussi': -1,
        'memoire_solide': 'x',
        'un_mois': [31, 30],
        'demi_collection': 115,
        'champion_duel': null,
      }),
      const BadgeRules(),
    );
    expect(
      read({
        'une_semaine': 5,
        'defi_reussi': 8,
        'memoire_solide': 10,
        'un_mois': [10, 20],
        'demi_collection': 30,
        'champion_duel': 3,
      }),
      const BadgeRules(
        weekDays: 5,
        challengeOver: 8,
        masteredCards: 10,
        monthDays: 10,
        monthWindow: 20,
        completedSurahs: 30,
        duelsWon: 3,
      ),
    );
  });

  test('raising a threshold never takes a badge back', () async {
    await create();
    await h.seedCards(20);
    expect((await progress(QuizBadge.memory))!.earned, isTrue);
    final harder = CheckBadgesUseCase(
      badges: BadgeRepositoryImpl(() async => h.database.db),
      performance: PerformanceRepositoryImpl(() async => h.database.db),
      activity: h.practiceActivity,
      practice: h.practiceSummary,
      progress: h.progress,
      collection: h.collection,
      rules: _Rules(const BadgeRules(masteredCards: 40)),
      clock: h.clock,
    );
    final memory = (await harder()).firstWhere(
      (b) => b.badge == QuizBadge.memory,
    );
    expect(memory.target, 40);
    expect(memory.earned, isTrue);
  });
}

class _Rules implements QuizRulesRepository {
  final BadgeRules badges;

  _Rules(this.badges);

  @override
  Future<QuizRules> rules() async => QuizRules(
    reviewStepsDays: QuizRules.defaults.reviewStepsDays,
    errorReturnStep: 1,
    hintKeepsStep: true,
    stars: const {},
    games: QuizRules.defaults.games,
    activeWaves: const {1},
    badges: badges,
  );
}
