import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/reading/reading_stats_calculator.dart';
import '../../../domain/entities/quiz/performance.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/surah_facts_catalog.dart';
import '../../widgets/quiz/performance_widgets.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../reading_stats_page.dart';
import 'performance_page.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

typedef _Data = ({
  Performance performance,
  ReadingStats reading,
  QuizTexts texts,
});

/// « Tous mes chiffres » (FunPerfChiffres): the quiz, then the reading
/// goals, with the way to « Ma lecture ».
class PerformanceFiguresPage extends StatelessWidget {
  static const String routeName = '/quiz-performances-chiffres';

  final QuizServices? services;

  const PerformanceFiguresPage({super.key, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<_Data>(
      reloadOnReturn: true,
      load: () async => (
        performance: await services.performance!.load(),
        reading: await services.performance!.reading(),
        texts: await services.textsRepository.texts(),
      ),
      builder: (context, data, reload) => _View(data: data),
    );
  }
}

class _View extends StatelessWidget {
  final _Data data;

  const _View({required this.data});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (:performance, :reading, :texts) = data;
    final numbers = NumberFormat.decimalPattern(texts.language);
    final percent = performance.total.alonePercent;
    final time = reading.activeReadingTime;
    String counted(int n, QuizTextKey one, QuizTextKey many) =>
        countedText(texts, n, one: one, many: many);
    final green = (c.greenLight, c.green);
    final gold = (c.haloMuted, c.onGold);
    final quiz = [
      _Figure(
        icon: Icons.help_outline_rounded,
        colors: green,
        value: numbers.format(performance.total.questions),
        label: counted(
          performance.total.questions,
          QuizTextKeys.performancesReponduesUne,
          QuizTextKeys.performancesRepondues,
        ),
      ),
      _Figure(
        key: const ValueKey('perf-percent'),
        icon: Icons.check_rounded,
        colors: green,
        value: percent == null ? '—' : '$percent %',
        label: texts.of(QuizTextKeys.performancesTrouveesPremierCoup),
      ),
      _Figure(
        icon: Icons.replay_rounded,
        colors: gold,
        value: numbers.format(performance.masteredCards),
        label: counted(
          performance.masteredCards,
          QuizTextKeys.performancesMaitriseesUne,
          QuizTextKeys.performancesMaitrisees,
        ),
      ),
      if (performance.challengeRecord case final record?)
        _Figure(
          key: const ValueKey('perf-challenge'),
          icon: Icons.favorite_border_rounded,
          colors: (c.errorBackground, c.danger),
          value: record == 0 ? '—' : '$record',
          label: texts.of(QuizTextKeys.performancesRecordDefi),
        ),
      if (performance.completedSurahs case final surahs?)
        _Figure(
          key: const ValueKey('perf-collection'),
          icon: Icons.grid_view_rounded,
          colors: green,
          value: '$surahs / ${SurahFactsCatalog.surahCount}',
          label: texts.of(QuizTextKeys.performancesSouratesCollection),
        ),
      if (performance.duelsWon case final duels?)
        _Figure(
          key: const ValueKey('perf-duels'),
          icon: Icons.people_alt_outlined,
          colors: gold,
          value: '$duels',
          label: counted(
            duels,
            QuizTextKeys.performancesDuelsGagnesUn,
            QuizTextKeys.performancesDuelsGagnes,
          ),
        ),
    ];
    final goals = [
      _Figure(
        key: const ValueKey('perf-pages'),
        icon: Icons.auto_stories_outlined,
        colors: green,
        value: numbers.format(reading.totalPagesValidated),
        label: counted(
          reading.totalPagesValidated,
          QuizTextKeys.performancesPagesLuesUne,
          QuizTextKeys.performancesPagesLues,
        ),
      ),
      _Figure(
        icon: Icons.star_border_rounded,
        colors: gold,
        value: '${reading.completedKhatmCount}',
        label: counted(
          reading.completedKhatmCount,
          QuizTextKeys.performancesKhatmsUn,
          QuizTextKeys.performancesKhatms,
        ),
      ),
      _Figure(
        icon: Icons.schedule_rounded,
        colors: green,
        value: time.inHours > 0
            ? texts.of(QuizTextKeys.performancesHeures, {'n': time.inHours})
            : texts.of(QuizTextKeys.performancesMinutes, {'n': time.inMinutes}),
        label: texts.of(QuizTextKeys.performancesLectureActive),
      ),
      _Figure(
        icon: Icons.speed_rounded,
        colors: gold,
        value: NumberFormat(
          '0.#',
          texts.language,
        ).format(reading.averagePerDayLast30),
        label: texts.of(QuizTextKeys.performancesMoyenne),
      ),
    ];
    return PerformanceScaffold(
      title: texts.of(QuizTextKeys.performancesChiffresTitre),
      children: [
        PerformanceSectionTitle(
          title: texts.of(QuizTextKeys.performancesSectionQuiz),
        ),
        ..._pairs(quiz),
        const SizedBox(height: 24),
        PerformanceSectionTitle(
          title: texts.of(QuizTextKeys.performancesSectionLecture),
          trailing: Text(
            texts.of(QuizTextKeys.performancesDansTesObjectifs),
            style: QuizTextStyles.poppins(size: 13, color: c.inkSecondary),
          ),
        ),
        ..._pairs(goals),
        const SizedBox(height: 12),
        PerformanceCard(
          key: const ValueKey('perf-my-reading'),
          onTap: () =>
              Navigator.of(context).pushNamed(ReadingStatsPage.routeName),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      texts.of(QuizTextKeys.performancesMaLecture),
                      style: QuizTextStyles.poppins(
                        weight: FontWeight.w700,
                        color: c.green,
                      ),
                    ),
                    Text(
                      texts.of(QuizTextKeys.performancesMaLectureTexte),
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
        ),
      ],
    );
  }

  static List<Widget> _pairs(List<Widget> figures) => [
    for (var i = 0; i < figures.length; i += 2) ...[
      const SizedBox(height: 12),
      PerformancePair(children: figures.skip(i).take(2).toList()),
    ],
  ];
}

class _Figure extends StatelessWidget {
  final IconData icon;

  /// Background and icon.
  final (Color, Color) colors;
  final String value;
  final String label;

  const _Figure({
    super.key,
    required this.icon,
    required this.colors,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return MergeSemantics(
      child: PerformanceCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: colors.$1,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: colors.$2),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: QuizTextStyles.poppins(
                size: 23,
                weight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            Text(
              label,
              style: QuizTextStyles.poppins(size: 12.5, color: c.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
