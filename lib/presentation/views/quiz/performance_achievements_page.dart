import 'package:flutter/material.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/navigation/quiz_page_route.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_badge.dart';
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/medal_usecases.dart';
import '../../widgets/quiz/badge_widgets.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/performance_widgets.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'medal_pages.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'recit_page.dart';

typedef _Data = ({
  List<RecitMedal>? medals,
  List<BadgeProgress> badges,
  BadgeRules rules,
  QuizTexts texts,
});

/// « Mes réussites » (FunPerfReussites): the story medals and the badges.
class PerformanceAchievementsPage extends StatelessWidget {
  static const String routeName = '/quiz-performances-reussites';

  final QuizServices? services;

  const PerformanceAchievementsPage({super.key, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<_Data>(
      reloadOnReturn: true,
      load: () async {
        final rules = await services.rules.rules();
        return (
          medals: QuizFeatures(rules).isAvailable(QuizFeature.recits)
              ? await services.medals()
              : null,
          badges: await services.performance!.badges(),
          rules: rules.badges,
          texts: await services.textsRepository.texts(),
        );
      },
      builder: (context, data, reload) {
        final (:medals, :badges, :rules, :texts) = data;
        return PerformanceScaffold(
          title: texts.of(QuizTextKeys.performancesReussitesTitre),
          children: [
            if (medals != null) ...[
              PerformanceSectionTitle(
                title: texts.of(QuizTextKeys.performancesMedaillesRecits),
                trailing: QuizTextButton(
                  key: const ValueKey('perf-all-medals'),
                  label: texts.of(QuizTextKeys.performancesToutVoir),
                  color: QuizColors.of(context).green,
                  onPressed: () =>
                      Navigator.of(context).pushNamed(MedalsPage.routeName),
                ),
              ),
              _Medals(medals: medals, texts: texts),
              const SizedBox(height: 24),
            ],
            PerformanceSectionTitle(
              title: texts.of(QuizTextKeys.performancesBadges),
            ),
            for (final badge in badges) ...[
              const SizedBox(height: 12),
              _BadgeTile(badge: badge, rules: rules, texts: texts),
            ],
          ],
        );
      },
    );
  }
}

/// The count, the last medals earned and the next one.
class _Medals extends StatelessWidget {
  final List<RecitMedal> medals;
  final QuizTexts texts;

  const _Medals({required this.medals, required this.texts});

  static const _shown = 3;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final earned = medals.where((m) => m.earned).toList()
      ..sort((a, b) {
        final (first, second) = (a.earnedAt, b.earnedAt);
        if (first == null || second == null) return 0;
        return second.compareTo(first);
      });
    final next =
        medals.where((m) => m.state == MedalState.inProgress).firstOrNull ??
        medals.where((m) => !m.earned).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: QuizBar(
                  value: medals.isEmpty ? 0 : earned.length / medals.length,
                  height: 8,
                  color: c.goldDeep,
                  track: c.practice.none,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              texts.of(QuizTextKeys.performancesCompte, {
                'n': earned.length,
                'total': medals.length,
              }),
              style: QuizTextStyles.poppins(
                size: 14,
                weight: FontWeight.w700,
                color: c.inkBody,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        PerformanceCard(
          child: Column(
            children: [
              if (earned.isNotEmpty)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final medal in earned.take(_shown))
                      Expanded(
                        child: Builder(
                          builder: (context) => Semantics(
                            button: true,
                            label: medal.recit.character,
                            excludeSemantics: true,
                            onTap: () => _open(context, medal),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => QuizPageRoute.openFrom(
                                context,
                                () => _open(context, medal),
                              ),
                              child: Column(
                                children: [
                                  MedalCoin(
                                    arabic: medal.recit.nameAr,
                                    size: 72,
                                  ),
                                  Text(
                                    medal.recit.character,
                                    textAlign: TextAlign.center,
                                    style: QuizTextStyles.poppins(
                                      size: 13.5,
                                      weight: FontWeight.w700,
                                      color: c.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              if (earned.isNotEmpty && next != null)
                Divider(height: 28, color: c.warmBorder),
              if (next != null) _next(context, next),
            ],
          ),
        ),
      ],
    );
  }

  void _open(BuildContext context, RecitMedal medal) => Navigator.of(
    context,
  ).pushNamed(MedalPage.routeName, arguments: MedalArguments(medal.recit.id));

  Widget _next(BuildContext context, RecitMedal next) {
    final c = QuizColors.of(context);
    final button = QuizTextButton(
      key: const ValueKey('perf-next-medal'),
      label: texts.of(
        next.state == MedalState.inProgress
            ? QuizTextKeys.bilansReprendre
            : QuizTextKeys.performancesCommencer,
      ),
      color: c.green,
      onPressed: () => Navigator.of(context).pushNamed(
        RecitPage.routeName,
        arguments: RecitArguments(next.recit.id),
      ),
    );
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: MedalCoin(
                  arabic: next.recit.nameAr,
                  size: 44,
                  muted: true,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      texts.of(QuizTextKeys.bilansMedailleProchaine),
                      style: QuizTextStyles.poppins(
                        size: 12.5,
                        color: c.inkSecondary,
                      ),
                    ),
                    Text(
                      texts.of(QuizTextKeys.performancesRecitNom, {
                        'prophete': next.recit.character,
                      }),
                      style: QuizTextStyles.poppins(
                        size: 15,
                        weight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          button,
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final BadgeProgress badge;
  final BadgeRules rules;
  final QuizTexts texts;

  const _BadgeTile({
    required this.badge,
    required this.rules,
    required this.texts,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final earnedAt = badge.earnedAt;
    return MergeSemantics(
      child: PerformanceCard(
        key: ValueKey('perf-badge-${badge.badge.id}'),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            BadgeIcon(badge: badge.badge, earned: badge.earned),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    badgeTitle(texts, badge.badge),
                    style: QuizTextStyles.poppins(
                      weight: FontWeight.w700,
                      color: badge.earned ? c.ink : c.inkBody,
                    ),
                  ),
                  Text(
                    badgeText(texts, badge.badge, rules),
                    style: QuizTextStyles.poppins(
                      size: 13,
                      color: c.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (earnedAt != null)
                    Text(
                      texts.of(QuizTextKeys.performancesBadgeObtenu, {
                        'date': medalDate(earnedAt, texts),
                      }),
                      style: QuizTextStyles.poppins(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: c.onSuccess,
                      ),
                    )
                  else ...[
                    Text(
                      texts.of(QuizTextKeys.performancesCompte, {
                        'n': badge.current,
                        'total': badge.target,
                      }),
                      style: QuizTextStyles.poppins(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: c.inkBody,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ExcludeSemantics(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: badge.current / badge.target,
                          minHeight: 6,
                          color: c.streakStroke,
                          backgroundColor: c.practice.none,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
