import 'dart:math' as math;

import '../../../core/quiz/quiz_clock.dart';
import '../../../core/reading/local_date.dart';
import '../../entities/quiz/quiz_badge.dart';
import '../../entities/quiz/quiz_features.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/practice_activity_repository.dart';
import '../../repositories/quiz/badge_repository.dart';
import '../../repositories/quiz/performance_repository.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../practice_activity_usecases.dart';
import 'challenge_usecases.dart';
import 'collection_usecases.dart';

/// Computes the badges and keeps those just reached. Never called in the
/// transaction of an answer: on the quiz home and in Mes performances only.
///
/// The badge of a game switched off is neither shown nor earned; it is as
/// soon as the game is back.
class CheckBadgesUseCase {
  final BadgeRepository _badges;
  final PerformanceRepository _performance;
  final PracticeActivityRepository _activity;
  final LoadPracticeSummaryUseCase _practice;
  final QuizProgressRepository _progress;
  final LoadCollectionUseCase _collection;
  final QuizRulesRepository _rules;
  final QuizClock _clock;

  CheckBadgesUseCase({
    required BadgeRepository badges,
    required PerformanceRepository performance,
    required PracticeActivityRepository activity,
    required LoadPracticeSummaryUseCase practice,
    required QuizProgressRepository progress,
    required LoadCollectionUseCase collection,
    required QuizRulesRepository rules,
    required QuizClock clock,
  }) : _badges = badges,
       _performance = performance,
       _activity = activity,
       _practice = practice,
       _progress = progress,
       _collection = collection,
       _rules = rules,
       _clock = clock;

  /// The game a badge depends on; null for the days of practice.
  static QuizFeature? featureOf(QuizBadge badge) => switch (badge) {
    QuizBadge.oneWeek || QuizBadge.oneMonth => null,
    QuizBadge.challenge => QuizFeature.challenge,
    QuizBadge.memory => QuizFeature.revision,
    QuizBadge.halfCollection ||
    QuizBadge.fullCollection => QuizFeature.collection,
    QuizBadge.duelChampion => QuizFeature.duel,
  };

  Future<List<BadgeProgress>> call() async {
    final rules = await _rules.rules();
    final features = QuizFeatures(rules);
    final shown = [
      for (final badge in QuizBadge.values)
        if (featureOf(badge) case final feature
            when feature == null || features.isAvailable(feature))
          badge,
    ];
    var earned = await _badges.earned();
    final values = {
      for (final badge in shown)
        if (!earned.containsKey(badge))
          badge: await _value(badge, rules.badges),
    };
    final reached = [
      for (final entry in values.entries)
        if (entry.value.best >= rules.badges.target(entry.key)) entry.key,
    ];
    if (reached.isNotEmpty) {
      await _badges.earn(reached, _clock.now());
      earned = await _badges.earned();
    }
    return [
      for (final badge in shown)
        BadgeProgress(
          badge: badge,
          target: rules.badges.target(badge),
          current: earned.containsKey(badge)
              ? rules.badges.target(badge)
              : math.min(values[badge]!.current, rules.badges.target(badge)),
          earnedAt: earned[badge]?.earnedAt,
        ),
    ];
  }

  /// The badges earned and not announced yet.
  Future<List<BadgeProgress>> toAnnounce() async {
    final badges = await call();
    final earned = await _badges.earned();
    return [
      for (final badge in badges)
        if (earned[badge.badge] case final kept? when !kept.announced) badge,
    ];
  }

  Future<void> markAnnounced(List<BadgeProgress> badges) =>
      _badges.markAnnounced([for (final b in badges) b.badge], _clock.now());

  /// Where the player is now, and the best ever, which earns the badge.
  Future<({int current, int best})> _value(
    QuizBadge badge,
    BadgeRules rules,
  ) async {
    ({int current, int best}) same(int value) => (current: value, best: value);
    switch (badge) {
      case QuizBadge.oneWeek:
        final practice = await _practice();
        return (current: practice.currentStreak, best: practice.bestStreak);
      case QuizBadge.challenge:
        return same(
          await _progress.bestScore(
            QuizSessionKind.challenge,
            ChallengeMode.lives.id,
          ),
        );
      case QuizBadge.memory:
        return same(await _performance.masteredCards());
      case QuizBadge.oneMonth:
        final days = (await _activity.practiceKinds()).keys.toSet();
        return daysInWindow(days, _clock.today(), rules.monthWindow);
      case QuizBadge.halfCollection || QuizBadge.fullCollection:
        return same((await _collection())?.completedCount ?? 0);
      case QuizBadge.duelChampion:
        return same(await _performance.duelsWon());
    }
  }

  /// Days of [practiced] in the [window] days ending [today], and in the
  /// best [window] days ever.
  static ({int current, int best}) daysInWindow(
    Set<LocalDate> practiced,
    LocalDate today,
    int window,
  ) {
    final days = [
      for (final day in practiced)
        if (!day.isAfter(today)) day,
    ]..sort();
    var best = 0;
    var start = 0;
    for (var end = 0; end < days.length; end++) {
      while (days[start].daysUntil(days[end]) >= window) {
        start++;
      }
      best = math.max(best, end - start + 1);
    }
    return (
      current: days.where((day) => day.daysUntil(today) < window).length,
      best: best,
    );
  }
}
