import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/reading/local_date.dart';
import '../../../domain/entities/practice/practice_calendar.dart';
import '../../../domain/entities/practice/practice_summary.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../widgets/quiz/performance_widgets.dart';
import '../../widgets/quiz/quiz_choice_chip.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quiz_counted_texts.dart';
import 'quiz_day_format.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

typedef _Data = ({
  PracticeCalendar calendar,
  PracticeSummary practice,
  List<(LocalDate, int)> questions,
  QuizTexts texts,
});

/// « Mon calendrier » (FunPerfCal): the days of practice by month, and the
/// questions per day.
class PerformanceCalendarPage extends StatelessWidget {
  static const String routeName = '/quiz-performances-calendrier';

  /// Days of the chart to choose from.
  static const periods = [7, 14, 30];

  final QuizServices? services;

  const PerformanceCalendarPage({super.key, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<_Data>(
      reloadOnReturn: true,
      load: () async => (
        calendar: await services.performance!.calendar(),
        practice: await services.practiceSummary(),
        questions: await services.performance!.questionsPerDay(periods.last),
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
    final (:calendar, :practice, :questions, :texts) = data;
    final grace = practice.currentStreak == 0
        ? null
        : practice.graceLeft > 0
        ? QuizTextKeys.performancesGraceDisponible
        : practice.week.contains(PracticeDayStatus.grace)
        ? QuizTextKeys.performancesGraceUtilisee
        : null;
    return PerformanceScaffold(
      title: texts.of(QuizTextKeys.performancesCalendrierTitre),
      children: [
        _MonthCard(
          calendar: calendar,
          streak: practice.currentStreak,
          texts: texts,
        ),
        const SizedBox(height: 12),
        _QuestionsCard(questions: questions, texts: texts),
        if (grace != null) ...[
          const SizedBox(height: 12),
          PerformanceCard(
            key: const ValueKey('perf-grace'),
            color: c.revisionBand,
            child: Row(
              children: [
                Icon(Icons.shield_outlined, color: c.onHint),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    texts.of(grace),
                    style: QuizTextStyles.poppins(
                      size: 14,
                      height: 1.4,
                      color: c.onHint,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _MonthCard extends StatefulWidget {
  final PracticeCalendar calendar;
  final int streak;
  final QuizTexts texts;

  const _MonthCard({
    required this.calendar,
    required this.streak,
    required this.texts,
  });

  @override
  State<_MonthCard> createState() => _MonthCardState();
}

class _MonthCardState extends State<_MonthCard> {
  /// Months before the current one.
  int _back = 0;

  static QuizTextKey _label(CalendarDayState state) => switch (state) {
    CalendarDayState.both => QuizTextKeys.performancesJourLesDeux,
    CalendarDayState.reading => QuizTextKeys.performancesJourLecture,
    CalendarDayState.quiz => QuizTextKeys.performancesJourQuiz,
    CalendarDayState.grace => QuizTextKeys.performancesJourGrace,
    CalendarDayState.none => QuizTextKeys.performancesJourRien,
    CalendarDayState.upcoming => QuizTextKeys.performancesJourAVenir,
  };

  static (Color fill, Color ink) _colors(
    CalendarDayState state,
    QuizColors c,
  ) => switch (state) {
    CalendarDayState.both => (PracticeColors.both, c.surface),
    CalendarDayState.reading => (PracticeColors.reading, c.ink),
    CalendarDayState.quiz => (PracticeColors.quiz, c.ink),
    CalendarDayState.grace => (c.greenLight, c.green),
    CalendarDayState.none => (PracticeColors.none, c.inkSecondary),
    CalendarDayState.upcoming => (Colors.transparent, c.inkMuted),
  };

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final texts = widget.texts;
    final today = widget.calendar.today;
    final first = widget.calendar.firstMonth;
    final oldest = (today.year - first.year) * 12 + today.month - first.month;
    final back = _back.clamp(0, oldest);
    final shown = DateTime(today.year, today.month - back);
    final month = widget.calendar.month(shown.year, shown.month);
    final name = DateFormat('MMMM yyyy', 'fr').format(shown);
    final monday = DateTime(2026, 1, 5);
    return PerformanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                key: const ValueKey('perf-month-before'),
                onPressed: back < oldest
                    ? () => setState(() => _back = back + 1)
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
                color: c.green,
                tooltip: texts.of(QuizTextKeys.performancesMoisPrecedent),
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    '${name[0].toUpperCase()}${name.substring(1)}',
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 17,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('perf-month-after'),
                onPressed: back > 0
                    ? () => setState(() => _back = back - 1)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
                color: c.green,
                tooltip: texts.of(QuizTextKeys.performancesMoisSuivant),
              ),
            ],
          ),
          if (widget.streak > 0)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 18,
                  color: c.streakStroke,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    daysText(texts, widget.streak),
                    style: QuizTextStyles.poppins(
                      size: 14,
                      weight: FontWeight.w700,
                      color: c.onStreak,
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 10),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Text(
                      DateFormat(
                        'EEEEE',
                        'fr',
                      ).format(monday.add(Duration(days: i))).toUpperCase(),
                      textAlign: TextAlign.center,
                      style: QuizTextStyles.poppins(
                        size: 11,
                        weight: FontWeight.w700,
                        color: c.inkSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          GridView.count(
            key: ValueKey('perf-month-${shown.year}-${shown.month}'),
            crossAxisCount: 7,
            crossAxisSpacing: 5,
            mainAxisSpacing: 5,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < month.leadingBlanks; i++) const SizedBox(),
              for (final day in month.days)
                _DayCell(
                  day: day,
                  colors: _colors(day.state, c),
                  today: day.date == today,
                  label:
                      '${DateFormat('EEEE d MMMM', 'fr').format(day.date.toDateTime())}, '
                      '${texts.of(_label(day.state))}',
                ),
            ],
          ),
          const SizedBox(height: 14),
          // The label of each day says it already.
          ExcludeSemantics(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              runSpacing: 6,
              children: [
                for (final state in const [
                  CalendarDayState.both,
                  CalendarDayState.reading,
                  CalendarDayState.quiz,
                  CalendarDayState.grace,
                ])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: _colors(state, c).$1,
                          shape: BoxShape.circle,
                          border: state == CalendarDayState.grace
                              ? Border.all(color: c.green)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          texts.of(_label(state)),
                          style: QuizTextStyles.poppins(
                            size: 12.5,
                            color: c.inkBody,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final CalendarDay day;
  final (Color, Color) colors;
  final bool today;

  /// « mardi 8 décembre, Lecture ».
  final String label;

  const _DayCell({
    required this.day,
    required this.colors,
    required this.today,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final grace = day.state == CalendarDayState.grace;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        key: ValueKey('perf-day-${day.date.toIso()}-${day.state.name}'),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: colors.$1,
          borderRadius: BorderRadius.circular(9),
          border: today
              ? Border.all(color: c.streakStroke, width: 3)
              : grace
              ? Border.all(color: c.green)
              : null,
        ),
        child: FittedBox(
          child: Text(
            '${day.date.day}',
            style: QuizTextStyles.poppins(
              size: 13,
              weight: FontWeight.w700,
              color: colors.$2,
            ),
          ),
        ),
      ),
    );
  }
}

/// « Questions par jour », on 7, 14 or 30 days.
class _QuestionsCard extends StatefulWidget {
  /// The longest period, up to today.
  final List<(LocalDate, int)> questions;
  final QuizTexts texts;

  const _QuestionsCard({required this.questions, required this.texts});

  @override
  State<_QuestionsCard> createState() => _QuestionsCardState();
}

class _QuestionsCardState extends State<_QuestionsCard> {
  int _period = 14;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final texts = widget.texts;
    final days = widget.questions.sublist(widget.questions.length - _period);
    final highest = days.fold(0, (n, day) => math.max(n, day.$2));
    final total = days.fold(0, (n, day) => n + day.$2);
    final caption = QuizTextStyles.poppins(size: 12, color: c.inkSecondary);
    return PerformanceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PerformanceSectionTitle(
            title: texts.of(QuizTextKeys.performancesQuestionsParJour),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final period in PerformanceCalendarPage.periods)
                QuizChoiceChip(
                  key: ValueKey('perf-period-$period'),
                  label: texts.of(QuizTextKeys.performancesPeriode, {
                    'n': period,
                  }),
                  selected: period == _period,
                  onCard: true,
                  onTap: () => setState(() => _period = period),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (highest == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                texts.of(QuizTextKeys.performancesGraphiqueVide),
                textAlign: TextAlign.center,
                style: QuizTextStyles.poppins(size: 14, color: c.inkSecondary),
              ),
            )
          else
            Semantics(
              label: texts.of(QuizTextKeys.performancesGraphiqueLecteur, {
                'n': total,
                'jours': _period,
                'max': highest,
              }),
              excludeSemantics: true,
              child: Column(
                children: [
                  SizedBox(
                    height: 110,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: _period > 14 ? 2 : 5,
                      children: [
                        for (final (i, day) in days.indexed)
                          Expanded(
                            child: Container(
                              // A day without question keeps a trace.
                              height: day.$2 == 0
                                  ? 3
                                  : math.max(8, 110 * day.$2 / highest),
                              decoration: BoxDecoration(
                                color: day.$2 == 0
                                    ? c.track
                                    : i == days.length - 1
                                    ? c.goldDeep
                                    : c.green,
                                borderRadius: BorderRadius.circular(
                                  _period > 14 ? 2 : 4,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 8,
                    children: [
                      Flexible(
                        child: Text(
                          quizShortDay(days.first.$1),
                          style: caption,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          texts.of(QuizTextKeys.performancesMaximum, {
                            'n': highest,
                          }),
                          style: caption,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          texts.of(QuizTextKeys.performancesAujourdhui),
                          textAlign: TextAlign.end,
                          style: caption,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
