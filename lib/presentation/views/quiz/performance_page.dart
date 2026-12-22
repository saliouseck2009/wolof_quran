import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/reading/local_date.dart';
import '../../../domain/entities/practice/practice_summary.dart';
import '../../../domain/entities/quiz/performance.dart';
import '../../../domain/entities/quiz/quiz_badge.dart';
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/surah_facts_catalog.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/performance_widgets.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'daily_question_page.dart';
import 'performance_achievements_page.dart';
import 'performance_calendar_page.dart';
import 'performance_figures_page.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'recit_page.dart';

typedef _Data = ({
  Performance performance,
  List<BadgeProgress> badges,
  QuizFeatures features,
  QuizTexts texts,
});

/// Mes performances (FunPerf), or FunPerfVide before the first day of
/// practice: the days of practice, the week, and the ways to the calendar,
/// the achievements and the figures.
class PerformancePage extends StatelessWidget {
  static const String routeName = '/quiz-performances';

  final QuizServices? services;

  const PerformancePage({super.key, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<_Data>(
      reloadOnReturn: true,
      load: () async => (
        performance: await services.performance!.load(),
        badges: await services.performance!.badges(),
        features: QuizFeatures(await services.rules.rules()),
        texts: await services.textsRepository.texts(),
      ),
      builder: (context, data, reload) =>
          data.performance.isEmpty ? _EmptyView(data: data) : _View(data: data),
    );
  }
}

/// [one] under two: « 0 badge », « 1 badge », « 2 badges ».
String countedText(
  QuizTexts texts,
  int n, {
  required QuizTextKey one,
  required QuizTextKey many,
}) {
  final key = n < 2 ? one : many;
  return texts.of(key, key.variables.contains('n') ? {'n': n} : const {});
}

class _View extends StatelessWidget {
  final _Data data;

  const _View({required this.data});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (:performance, :badges, :features, :texts) = data;
    final week = performance.week;
    final story = performance.weekStory;
    final percent = performance.total.alonePercent;
    final earned = badges.where((b) => b.earned).length;
    void open(String route, [Object? arguments]) =>
        Navigator.of(context).pushNamed(route, arguments: arguments);
    return PerformanceScaffold(
      title: texts.of(QuizTextKeys.performancesTitre),
      header: _Header(practice: performance.practice, texts: texts),
      children: [
        PerformanceSectionTitle(
          title: texts.of(QuizTextKeys.performancesTaSemaine),
          trailing: Text(
            _range(performance.weekStart, performance.weekEnd),
            style: QuizTextStyles.poppins(size: 13, color: c.inkSecondary),
          ),
        ),
        const SizedBox(height: 12),
        PerformancePair(
          children: [
            _WeekCard(
              key: const ValueKey('perf-week-questions'),
              color: const Color(0xFFF8EDCF),
              value: week.questions,
              label: countedText(
                texts,
                week.questions,
                one: QuizTextKeys.performancesQuestionsUne,
                many: QuizTextKeys.performancesQuestions,
              ),
              detail: switch (week.alone) {
                0 => null,
                1 => texts.of(QuizTextKeys.performancesPremierCoupUne),
                final n => texts.of(QuizTextKeys.performancesPremierCoup, {
                  'n': n,
                }),
              },
            ),
            if (features.isAvailable(QuizFeature.revision))
              _WeekCard(
                key: const ValueKey('perf-week-recovered'),
                color: const Color(0xFFE3F1EC),
                value: week.recovered,
                label: countedText(
                  texts,
                  week.recovered,
                  one: QuizTextKeys.performancesRetrouveesUne,
                  many: QuizTextKeys.performancesRetrouvees,
                ),
                detail: texts.of(QuizTextKeys.performancesEnRevision),
              ),
          ],
        ),
        if (story != null && features.isAvailable(QuizFeature.recits)) ...[
          const SizedBox(height: 12),
          PerformanceCard(
            key: const ValueKey('perf-week-story'),
            onTap: () =>
                open(RecitPage.routeName, RecitArguments(story.recit.id)),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Text(
                    story.recit.nameAr,
                    textDirection: TextDirection.rtl,
                    textScaler: TextScaler.noScaling,
                    style: QuizTextStyles.arabic(
                      size: 40,
                      color: c.green,
                    ).copyWith(height: 1.3),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        texts.of(QuizTextKeys.performancesRecitSemaine),
                        style: QuizTextStyles.poppins(
                          size: 11,
                          weight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: c.onGold,
                        ),
                      ),
                      Text(
                        story.count == 1
                            ? texts.of(
                                QuizTextKeys.performancesRecitManchesUne,
                                {'prophete': story.recit.character},
                              )
                            : texts.of(QuizTextKeys.performancesRecitManches, {
                                'prophete': story.recit.character,
                                'n': story.count,
                              }),
                        style: QuizTextStyles.poppins(
                          weight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        PerformanceSectionTitle(
          title: texts.of(QuizTextKeys.performancesExplorer),
        ),
        const SizedBox(height: 12),
        _ExploreTile(
          key: const ValueKey('perf-calendar'),
          icon: Icons.calendar_month_rounded,
          title: texts.of(QuizTextKeys.performancesCalendrierTitre),
          subtitle: texts.of(QuizTextKeys.performancesCalendrierTexte),
          onTap: () => open(PerformanceCalendarPage.routeName),
        ),
        const SizedBox(height: 12),
        _ExploreTile(
          key: const ValueKey('perf-achievements'),
          icon: Icons.emoji_events_rounded,
          title: texts.of(QuizTextKeys.performancesReussitesTitre),
          subtitle: [
            if (features.isAvailable(QuizFeature.recits))
              countedText(
                texts,
                performance.medalsEarned,
                one: QuizTextKeys.performancesReussitesMedaillesUne,
                many: QuizTextKeys.performancesReussitesMedailles,
              ),
            countedText(
              texts,
              earned,
              one: QuizTextKeys.performancesReussitesBadgesUn,
              many: QuizTextKeys.performancesReussitesBadges,
            ),
          ].join(' · '),
          onTap: () => open(PerformanceAchievementsPage.routeName),
        ),
        const SizedBox(height: 12),
        _ExploreTile(
          key: const ValueKey('perf-figures'),
          icon: Icons.bar_chart_rounded,
          title: texts.of(QuizTextKeys.performancesChiffresTitre),
          subtitle: percent == null
              ? texts.of(QuizTextKeys.performancesChiffresTexteAucune)
              : performance.total.questions == 1
              ? texts.of(QuizTextKeys.performancesChiffresTexteUne, {
                  'p': percent,
                })
              : texts.of(QuizTextKeys.performancesChiffresTexte, {
                  'n': performance.total.questions,
                  'p': percent,
                }),
          onTap: () => open(PerformanceFiguresPage.routeName),
        ),
      ],
    );
  }

  /// « 21 – 27 novembre », « 30 novembre – 6 décembre ».
  static String _range(LocalDate from, LocalDate to) {
    final start = DateFormat(
      from.month == to.month ? 'd' : 'd MMMM',
      'fr',
    ).format(from.toDateTime());
    return '$start – ${DateFormat('d MMMM', 'fr').format(to.toDateTime())}';
  }
}

/// The streak in its ring, filled by the week; the seven days; the record.
class _Header extends StatelessWidget {
  final PracticeSummary practice;
  final QuizTexts texts;

  const _Header({required this.practice, required this.texts});

  @override
  Widget build(BuildContext context) {
    final done = practice.week
        .where((day) => day == PracticeDayStatus.done)
        .length;
    return Padding(
      padding: const EdgeInsets.only(left: 8, top: 4),
      child: Column(
        children: [
          _Ring(
            value: practice.currentStreak,
            label: practice.currentStreak < 2
                ? texts.of(QuizTextKeys.performancesJoursAffileeUn)
                : texts.of(QuizTextKeys.performancesJoursAffilee),
            progress: done / 7,
          ),
          const SizedBox(height: 14),
          _WeekDots(week: practice.week, texts: texts),
          const SizedBox(height: 14),
          PerformancePair(
            children: [
              _HeaderFigure(
                value: '$done / 7',
                label: texts.of(QuizTextKeys.performancesCetteSemaine),
              ),
              _HeaderFigure(
                value: practice.bestStreak == 1
                    ? texts.of(QuizTextKeys.accueilJoursUn)
                    : texts.of(QuizTextKeys.accueilJours, {
                        'n': practice.bestStreak,
                      }),
                label: texts.of(QuizTextKeys.performancesTonRecord),
                gold: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderFigure extends StatelessWidget {
  final String value;
  final String label;
  final bool gold;

  const _HeaderFigure({
    required this.value,
    required this.label,
    this.gold = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.surface.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              value,
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(
                size: 18,
                weight: FontWeight.w700,
                color: gold ? c.goldSoft : c.surface,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 13, color: c.onGreenSoft),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  final int value;
  final String label;
  final double progress;

  const _Ring({
    required this.value,
    required this.label,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return MergeSemantics(
      child: SizedBox.square(
        dimension: 136,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 7,
                strokeCap: StrokeCap.round,
                color: c.goldSoft,
                backgroundColor: c.surface.withValues(alpha: 0.16),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: FittedBox(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      size: 24,
                      color: value == 0 ? c.onGreenSoft : c.streak,
                    ),
                    Text(
                      '$value',
                      style: QuizTextStyles.poppins(
                        size: 44,
                        weight: FontWeight.w700,
                        height: 1.1,
                        color: c.surface,
                      ),
                    ),
                    Text(
                      label,
                      style: QuizTextStyles.poppins(
                        size: 13,
                        weight: FontWeight.w600,
                        color: c.surface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekDots extends StatelessWidget {
  final List<PracticeDayStatus> week;
  final QuizTexts texts;

  const _WeekDots({required this.week, required this.texts});

  static const _letters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < 7; i++)
          Semantics(
            container: true,
            label:
                // Monday 5 January 2026 and the days after it.
                '${DateFormat('EEEE', 'fr').format(DateTime(2026, 1, 5 + i))}, '
                '${texts.of(switch (week[i]) {
                  PracticeDayStatus.done => QuizTextKeys.performancesJourFait,
                  PracticeDayStatus.grace => QuizTextKeys.performancesJourGrace,
                  PracticeDayStatus.missed => QuizTextKeys.performancesJourRien,
                  PracticeDayStatus.today => QuizTextKeys.performancesAujourdhui,
                  PracticeDayStatus.upcoming => QuizTextKeys.performancesJourAVenir,
                })}',
            excludeSemantics: true,
            child: _Dot(status: week[i], letter: _letters[i]),
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final PracticeDayStatus status;
  final String letter;

  const _Dot({required this.status, required this.letter});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final faint = c.surface.withValues(alpha: 0.14);
    final (
      Color fill,
      Color border,
      IconData? icon,
      Color ink,
    ) = switch (status) {
      PracticeDayStatus.done => (
        c.goldSoft,
        c.goldSoft,
        Icons.check_rounded,
        c.greenDark,
      ),
      PracticeDayStatus.grace => (
        faint,
        c.goldSoft,
        Icons.shield_outlined,
        c.goldSoft,
      ),
      PracticeDayStatus.today => (c.surface, c.streakStroke, null, c.ink),
      PracticeDayStatus.missed || PracticeDayStatus.upcoming => (
        faint,
        c.surface.withValues(alpha: 0.35),
        null,
        c.surface,
      ),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: border, width: 2),
          ),
          child: icon == null ? null : Icon(icon, size: 17, color: ink),
        ),
        const SizedBox(height: 3),
        Text(
          letter,
          style: QuizTextStyles.poppins(
            size: 11,
            weight: FontWeight.w700,
            color: c.surface,
          ),
        ),
      ],
    );
  }
}

class _WeekCard extends StatelessWidget {
  final Color color;
  final int value;
  final String label;
  final String? detail;

  const _WeekCard({
    super.key,
    required this.color,
    required this.value,
    required this.label,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return MergeSemantics(
      child: PerformanceCard(
        color: color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: QuizTextStyles.poppins(
                size: 36,
                weight: FontWeight.w700,
                height: 1.2,
                color: c.ink,
              ),
            ),
            Text(
              label,
              style: QuizTextStyles.poppins(
                weight: FontWeight.w700,
                height: 1.3,
                color: c.ink,
              ),
            ),
            if (detail case final detail?) ...[
              const SizedBox(height: 4),
              Text(
                detail,
                style: QuizTextStyles.poppins(size: 13, color: c.inkBody),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExploreTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ExploreTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return PerformanceCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: c.green, size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: QuizTextStyles.poppins(
                    weight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                Text(
                  subtitle,
                  style: QuizTextStyles.poppins(
                    size: 13,
                    color: c.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: c.inkSecondary),
        ],
      ),
    );
  }
}

/// FunPerfVide: no day of practice yet.
class _EmptyView extends StatelessWidget {
  final _Data data;

  const _EmptyView({required this.data});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (:performance, badges: _, :features, :texts) = data;
    return PerformanceScaffold(
      title: texts.of(QuizTextKeys.performancesTitre),
      header: Padding(
        padding: const EdgeInsets.only(left: 8, top: 4),
        child: Column(
          children: [
            _Ring(
              value: 0,
              label: texts.of(QuizTextKeys.performancesVideJour),
              progress: 0,
            ),
            const SizedBox(height: 14),
            Text(
              texts.of(QuizTextKeys.etatsVidesPerformancesTitre),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(
                size: 20,
                weight: FontWeight.w700,
                color: c.surface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              texts.of(QuizTextKeys.etatsVidesPerformancesTexte),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 14, color: c.onGreenSoft),
            ),
            const SizedBox(height: 14),
            _WeekDots(week: performance.practice.week, texts: texts),
          ],
        ),
      ),
      children: [
        PerformanceSectionTitle(
          title: texts.of(QuizTextKeys.performancesVideAttend),
        ),
        const SizedBox(height: 12),
        PerformancePair(
          children: [
            if (features.isAvailable(QuizFeature.recits))
              _ToWin(
                coin: const MedalCoin(arabic: 'آدم', size: 52, muted: true),
                value: '0 / ${performance.medalCount}',
                label: texts.of(QuizTextKeys.performancesVideMedailles),
              ),
            if (performance.completedSurahs != null)
              _ToWin(
                coin: const _BlankCoin('1'),
                value: '0 / ${SurahFactsCatalog.surahCount}',
                label: texts.of(QuizTextKeys.performancesVideSourates),
              ),
            _ToWin(
              coin: const _BlankCoin('?'),
              value: '0',
              label: texts.of(QuizTextKeys.performancesVideQuestions),
            ),
          ],
        ),
        const SizedBox(height: 14),
        PerformanceCard(
          color: c.halo,
          child: Text(
            texts.of(QuizTextKeys.etatsVidesPerformancesInfo),
            style: QuizTextStyles.poppins(
              size: 14,
              height: 1.45,
              color: c.onNotice,
            ),
          ),
        ),
        if (features.isAvailable(QuizFeature.dailyQuestion)) ...[
          const SizedBox(height: 28),
          Semantics(
            container: true,
            child: QuizPrimaryButton(
              key: const ValueKey('perf-first-question'),
              tone: QuizButtonTone.gold,
              icon: Icons.play_arrow_rounded,
              label: texts.of(QuizTextKeys.performancesVideJouer),
              onPressed: () =>
                  Navigator.of(context).pushNamed(DailyQuestionPage.routeName),
            ),
          ),
        ],
      ],
    );
  }
}

class _ToWin extends StatelessWidget {
  final Widget coin;
  final String value;
  final String label;

  const _ToWin({required this.coin, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return MergeSemantics(
      child: PerformanceCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Column(
          children: [
            ExcludeSemantics(
              child: SizedBox(height: 62, child: Center(child: coin)),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: QuizTextStyles.poppins(
                size: 18,
                weight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 12.5, color: c.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// A pale coin for what has no medal of its own.
class _BlankCoin extends StatelessWidget {
  final String sign;

  const _BlankCoin(this.sign);

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: PracticeColors.none,
        shape: BoxShape.circle,
        border: Border.all(color: c.warmBorder, width: 3),
      ),
      child: Text(
        sign,
        textScaler: TextScaler.noScaling,
        style: QuizTextStyles.poppins(
          size: 20,
          weight: FontWeight.w700,
          color: c.inkMuted,
        ),
      ),
    );
  }
}
