import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_badge.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import 'medal_coin.dart';
import 'quiz_buttons.dart';
import 'quiz_sheet.dart';
import 'quiz_stage.dart';
import 'quiz_text_styles.dart';

String badgeTitle(QuizTexts texts, QuizBadge badge) => texts.of(switch (badge) {
  QuizBadge.oneWeek => QuizTextKeys.badgesUneSemaineTitre,
  QuizBadge.challenge => QuizTextKeys.badgesDefiReussiTitre,
  QuizBadge.memory => QuizTextKeys.badgesMemoireSolideTitre,
  QuizBadge.oneMonth => QuizTextKeys.badgesUnMoisTitre,
  QuizBadge.halfCollection => QuizTextKeys.badgesDemiCollectionTitre,
  QuizBadge.fullCollection => QuizTextKeys.badgesCollectionCompleteTitre,
  QuizBadge.duelChampion => QuizTextKeys.badgesChampionDuelTitre,
});

/// What the badge asks for, with the thresholds of [rules].
String badgeText(QuizTexts texts, QuizBadge badge, BadgeRules rules) =>
    switch (badge) {
      QuizBadge.oneWeek => texts.of(QuizTextKeys.badgesUneSemaineTexte, {
        'n': rules.weekDays,
      }),
      QuizBadge.challenge => texts.of(QuizTextKeys.badgesDefiReussiTexte, {
        'n': rules.challengeOver,
      }),
      QuizBadge.memory => texts.of(QuizTextKeys.badgesMemoireSolideTexte, {
        'n': rules.masteredCards,
      }),
      QuizBadge.oneMonth => texts.of(QuizTextKeys.badgesUnMoisTexte, {
        'n': rules.monthDays,
        'total': rules.monthWindow,
      }),
      QuizBadge.halfCollection => texts.of(
        QuizTextKeys.badgesDemiCollectionTexte,
        {'n': rules.completedSurahs},
      ),
      QuizBadge.fullCollection => texts.of(
        QuizTextKeys.badgesCollectionCompleteTexte,
      ),
      QuizBadge.duelChampion => texts.of(QuizTextKeys.badgesChampionDuelTexte, {
        'n': rules.duelsWon,
      }),
    };

/// The coloured square of a badge; grey until earned.
class BadgeIcon extends StatelessWidget {
  final QuizBadge badge;
  final bool earned;
  final double size;

  const BadgeIcon({
    super.key,
    required this.badge,
    required this.earned,
    this.size = 46,
  });

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (badge) {
      QuizBadge.oneWeek => (
        const Color(0xFFE8763A),
        Icons.local_fire_department_rounded,
      ),
      QuizBadge.challenge => (const Color(0xFFD2453F), Icons.favorite_rounded),
      QuizBadge.memory => (const Color(0xFF7A5F12), Icons.replay_rounded),
      QuizBadge.oneMonth => (
        const Color(0xFF3A4A9E),
        Icons.calendar_month_rounded,
      ),
      QuizBadge.halfCollection => (
        const Color(0xFF00695F),
        Icons.grid_view_rounded,
      ),
      QuizBadge.fullCollection => (const Color(0xFFB8860B), Icons.apps_rounded),
      QuizBadge.duelChampion => (
        const Color(0xFF8A4B2A),
        Icons.people_alt_rounded,
      ),
    };
    final c = QuizColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: earned ? color : c.practice.none,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        icon,
        size: size * 0.52,
        color: earned ? c.onFill : c.inkMuted,
      ),
    );
  }
}

/// « Nouveau badge »: one sheet for every badge earned since the last one,
/// on the quiz home, never during a game. True to see the badges.
Future<bool> showBadgeSheet(
  BuildContext context, {
  required List<BadgeProgress> badges,
  required QuizTexts texts,
  required BadgeRules rules,
}) async =>
    await showQuizSheet<bool>(
      context: context,
      builder: (context) {
        final c = QuizColors.of(context);
        final one = badges.length == 1;
        return QuizStage.result(
          celebrates: true,
          child: QuizConfetti(
            falls: true,
            resting: const [],
            child: Column(
              key: const ValueKey('badge-sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  one
                      ? texts.of(QuizTextKeys.badgesNouveau)
                      : texts.of(QuizTextKeys.badgesNouveaux, {
                          'n': badges.length,
                        }),
                  textAlign: TextAlign.center,
                  style: QuizTextStyles.poppins(
                    size: 12.5,
                    weight: FontWeight.w700,
                    letterSpacing: 0.9,
                    color: c.onGold,
                  ),
                ),
                const SizedBox(height: 14),
                for (final (i, badge) in badges.indexed) ...[
                  MergeSemantics(
                    child: Row(
                      children: [
                        QuizStep.pop(
                          order: 2 + i,
                          child: BadgeIcon(
                            badge: badge.badge,
                            earned: true,
                            size: 56,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                badgeTitle(texts, badge.badge),
                                style: QuizTextStyles.poppins(
                                  size: 18,
                                  weight: FontWeight.w700,
                                  color: c.ink,
                                ),
                              ),
                              Text(
                                badgeText(texts, badge.badge, rules),
                                style: QuizTextStyles.poppins(
                                  size: 14,
                                  color: c.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Text(
                  texts.of(
                    one
                        ? QuizTextKeys.badgesPourToujours
                        : QuizTextKeys.badgesPourToujoursPlusieurs,
                  ),
                  textAlign: TextAlign.center,
                  style: QuizTextStyles.poppins(size: 15, color: c.inkBody),
                ),
                const SizedBox(height: 16),
                QuizPrimaryButton(
                  label: texts.of(QuizTextKeys.badgesContinuer),
                  onPressed: () => Navigator.of(context).pop(false),
                ),
                QuizTextButton(
                  key: const ValueKey('badge-see'),
                  label: texts.of(QuizTextKeys.badgesVoir),
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ),
        );
      },
    ) ??
    false;
