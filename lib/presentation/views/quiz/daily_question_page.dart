import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/reading/local_date.dart';
import '../../../domain/entities/practice/practice_summary.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/quiz_answer_button.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_report_button.dart';
import '../../widgets/quiz/quiz_result_panel.dart';
import '../../widgets/quiz/quiz_story_card.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quick_round_page.dart';
import 'quiz_counted_texts.dart';
import 'quiz_day_format.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';

/// FunQdj, then FunQdjFin or FunQdjOups; once played, the answer is shown
/// again read-only. Leaving before answering records nothing: the same
/// question waits for the rest of the day.
class DailyQuestionPage extends StatelessWidget {
  static const String routeName = '/quiz-qdj';

  final QuizServices? services;

  const DailyQuestionPage({super.key, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<_DailyStart>(
      load: () async => _DailyStart(
        session: await services.startDailyQuestion(),
        resources: await services.resources(),
        practice: await services.practiceSummary(),
        today: services.clock.today(),
        quickRoundCount: (await services.rules.rules()).quickRoundQuestionCount,
      ),
      builder: (context, start, _) {
        if (start.session.isCompleted) return _DailyReview(start: start);
        return BlocProvider(
          create: (_) => QuizGameCubit(
            start.session,
            record: services.recordAnswer,
            saveHelp: services.saveHelp,
            clock: services.clock,
          ),
          child: BlocListener<QuizGameCubit, QuizGameState>(
            listenWhen: (previous, current) =>
                previous.phase != current.phase &&
                current.phase == QuizGamePhase.result,
            // Today's reminder is cancelled once the question is played.
            listener: (_, _) => unawaited(services.syncReminder()),
            child: _DailyGame(start: start),
          ),
        );
      },
    );
  }
}

class _DailyStart {
  final QuizSession session;
  final QuizResources resources;
  final PracticeSummary practice;
  final LocalDate today;
  final int quickRoundCount;

  const _DailyStart({
    required this.session,
    required this.resources,
    required this.practice,
    required this.today,
    required this.quickRoundCount,
  });

  QuizTexts get texts => resources.texts;

  QuizItem get item => session.items.single;

  String get recitId => item.context['recit_id'] ?? '';

  String get character => resources.catalog.recit(recitId)?.character ?? '';

  /// Days in a row once today counts: answering validates the day.
  int get streakAfterAnswer =>
      practice.todayDone ? practice.currentStreak : practice.currentStreak + 1;
}

class _DailyGame extends StatelessWidget {
  final _DailyStart start;

  const _DailyGame({required this.start});

  @override
  Widget build(BuildContext context) {
    final texts = start.texts;
    return QuizQuestionView(
      texts: texts,
      verses: start.resources.verses,
      chrome: QuizQuestionChrome(
        helpsEnabled: start.resources.helpsEnabled,
        vibrations: start.resources.vibrations,
        sounds: start.resources.sounds,
        tone: QuizCardTone.daily,
        cardLabel: (_) => texts.of(QuizTextKeys.questionQdjCarte, {
          'prophete': start.character,
        }),
        cardArabic: (_) =>
            start.resources.catalog.recit(start.recitId)?.nameAr ?? '',
        header: (context, state) => _DailyHeader(
          start: start,
          days: state.phase == QuizGamePhase.result
              ? start.streakAfterAnswer
              : start.practice.currentStreak,
        ),
        resultPanel: (context, state, item) => _DailyResultPanel(
          start: start,
          outcome: state.outcome ?? AnswerOutcome.wrong,
          withActions: true,
        ),
      ),
      onClose: () => Navigator.of(context).pop(),
    );
  }
}

/// The question of the day already played: read-only, no new answer.
class _DailyReview extends StatelessWidget {
  final _DailyStart start;

  const _DailyReview({required this.start});

  static const _letters = ['A', 'B', 'C', 'D'];

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final item = start.item;
    final answer = start.session.answers.first;
    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          _DailyHeader(start: start, days: start.practice.currentStreak),
          Expanded(
            child: SingleChildScrollView(
              padding: QuizLayout.padding(
                context,
                const EdgeInsets.fromLTRB(20, 8, 20, 20),
                safeSides: true,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    frenchSpaces(item.question),
                    style: QuizTextStyles.poppins(
                      size: 18,
                      weight: FontWeight.w700,
                      color: c.ink.withValues(alpha: 0.55),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < item.choices.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    QuizAnswerButton(
                      letter: _letters[i],
                      text: item.choices[i].text,
                      state: item.choices[i].correct
                          ? QuizAnswerState.correct
                          : i == answer.chosenIndex
                          ? QuizAnswerState.wrong
                          : QuizAnswerState.removed,
                      onTap: null,
                    ),
                  ],
                ],
              ),
            ),
          ),
          _DailyResultPanel(
            start: start,
            outcome: answer.outcome,
            withActions: false,
          ),
        ],
      ),
    );
  }
}

class _DailyHeader extends StatelessWidget {
  final _DailyStart start;
  final int days;

  const _DailyHeader({required this.start, required this.days});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.goldHeader, c.background],
        ),
      ),
      // Below the status bar: the gradient goes up to the top.
      padding: EdgeInsets.only(
        top: 8 + MediaQuery.paddingOf(context).top,
        bottom: 10,
      ),
      child: QuizColumn(
        maxWidth: QuizLayout.question(context),
        padding: const EdgeInsets.only(left: 8, right: 16),
        child: Row(
          children: [
            IconButton(
              key: const ValueKey('quiz-close'),
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(Icons.close_rounded, color: c.brownInk),
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    start.texts.of(QuizTextKeys.questionQdjTitre),
                    style: QuizTextStyles.poppins(
                      size: 11.5,
                      weight: FontWeight.w700,
                      letterSpacing: 0.9,
                      color: c.onHint,
                    ),
                  ),
                  Text(
                    quizFullDay(start.today, start.texts.language),
                    style: QuizTextStyles.poppins(
                      weight: FontWeight.w700,
                      color: c.brownInk,
                    ),
                  ),
                ],
              ),
            ),
            if (days > 0)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          size: 18,
                          color: c.streakStroke,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          daysText(start.texts, days),
                          style: QuizTextStyles.poppins(
                            weight: FontWeight.w700,
                            color: c.onStreak,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// FunQdjFin (right answer) or FunQdjOups (mistake). With [withActions],
/// « Encore 3 questions sur … » or « Rattrape-toi » and « Terminer »;
/// read-only, « Terminer » only.
class _DailyResultPanel extends StatelessWidget {
  final _DailyStart start;
  final AnswerOutcome outcome;
  final bool withActions;

  const _DailyResultPanel({
    required this.start,
    required this.outcome,
    required this.withActions,
  });

  void _playMore(BuildContext context) =>
      Navigator.of(context).pushReplacementNamed(
        QuickRoundPage.routeName,
        arguments: QuickRoundArguments(
          recitId: start.recitId.isEmpty ? null : start.recitId,
          excludeQuestionId: start.item.questionId,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final texts = start.texts;
    final item = start.item;
    final link = item.link;
    final success = outcome.isCorrect;
    final days = withActions
        ? start.streakAfterAnswer
        : start.practice.currentStreak;
    final count = start.quickRoundCount;
    final String continueLabel;
    if (!withActions) {
      continueLabel = texts.of(QuizTextKeys.bilansTerminer);
    } else if (success) {
      continueLabel = texts.of(QuizTextKeys.questionQdjEncore, {
        'n': count,
        'prophete': start.character,
      });
    } else {
      continueLabel = texts.of(QuizTextKeys.questionQdjRattrape, {'n': count});
    }
    return QuizResultPanel(
      key: const ValueKey('result-panel'),
      success: success,
      title: texts.of(
        success
            ? QuizTextKeys.questionBravo
            : QuizTextKeys.questionPasCetteFois,
      ),
      subtitle: success
          ? dayValidatedText(texts, days, anyway: false)
          : texts.of(QuizTextKeys.questionBonneReponseEtait, {
              'reponse': item.correctChoice.text,
            }),
      subtitleIcon: success ? Icons.local_fire_department_rounded : null,
      message: texts.of(
        success
            ? QuizTextKeys.messagesQdjBonne
            : QuizTextKeys.messagesQdjMauvaise,
      ),
      explanation: item.explanation,
      reference: start.resources.verses.reference(
        link.surah,
        link.ayah,
        link.ayahEnd,
      ),
      report: QuizReportButton(
        item: item,
        contentVersion: start.session.contentVersion,
        texts: texts,
      ),
      noteTitle: success ? null : dayValidatedText(texts, days, anyway: true),
      note: success ? null : texts.of(QuizTextKeys.questionQdjRevient),
      continueLabel: continueLabel,
      continueIcon: withActions && success ? Icons.play_arrow_rounded : null,
      onContinue: withActions
          ? () => _playMore(context)
          : () => Navigator.of(context).pop(),
      secondaryLabel: withActions
          ? texts.of(QuizTextKeys.bilansTerminer)
          : null,
      onSecondary: () => Navigator.of(context).pop(),
    );
  }
}
