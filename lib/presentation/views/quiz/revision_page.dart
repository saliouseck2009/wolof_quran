import 'package:flutter/material.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/reading/local_date.dart';
import '../../../domain/entities/quiz/progress/progress_rules.dart';
import '../../../domain/entities/quiz/progress/review_card.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/usecases/quiz/quiz_game_usecases.dart';
import '../../../domain/usecases/quiz/recit_overview_usecase.dart';
import '../../widgets/quiz/quiz_emblem.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_pill.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/review_steps_track.dart';
import 'quick_round_page.dart';
import 'quiz_day_format.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'recit_page.dart';
import 'revision_empty_view.dart';
import 'revision_game_page.dart';

class _RevisionStart {
  final List<ReviewCard> due;
  final QuizSession? inProgress;
  final ProgressRules rules;
  final QuizTexts texts;
  final LocalDate today;
  final LocalDate? nextDue;
  final int nextDueCount;

  /// For FunRevVide: the story to continue.
  final RecitsList recits;

  const _RevisionStart({
    required this.due,
    required this.inProgress,
    required this.rules,
    required this.texts,
    required this.today,
    required this.nextDue,
    required this.nextDueCount,
    required this.recits,
  });
}

/// FunRev: the cards due today, without question text nor prophet name
/// (31 revision questions have the story's character as answer), and the
/// revision steps. Nothing due: FunRevVide ([RevisionEmptyView]).
class RevisionPage extends StatelessWidget {
  static const String routeName = '/quiz-revision';

  final QuizServices? services;

  const RevisionPage({super.key, this.services});

  Future<_RevisionStart> _load(QuizServices services) async {
    final today = services.clock.today();
    final progress = services.progress;
    final due = await playableDueCards(
      progress,
      await services.recits.catalog(),
      today,
      limit: StartRevisionUseCase.maxCards,
    );
    final nextDue = await progress.nextDueDate();
    return _RevisionStart(
      due: due,
      inProgress: await progress.inProgress(
        QuizSessionKind.revision,
        StartRevisionUseCase.ref,
      ),
      rules: ProgressRules.from(await services.rules.rules()),
      texts: await services.textsRepository.texts(),
      today: today,
      nextDue: nextDue,
      nextDueCount: nextDue == null
          ? 0
          : (await progress.dueCards(nextDue)).length,
      recits: await LoadRecitsListUseCase(services.recits, progress)(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<_RevisionStart>(
      load: () => _load(services),
      builder: (context, start, reload) {
        Future<void> open(String route, [Object? arguments]) async {
          await Navigator.of(context).pushNamed(route, arguments: arguments);
          reload();
        }

        final inProgress = start.inProgress;
        final remaining = inProgress == null
            ? start.due.length
            : inProgress.queue.length - inProgress.position;
        if (remaining == 0) {
          return RevisionEmptyView(
            texts: start.texts,
            today: start.today,
            nextDue: start.nextDue,
            nextDueCount: start.nextDueCount,
            inProgressRecit: start.recits.inProgress,
            onContinueRecit: (recitId) =>
                open(RecitPage.routeName, RecitArguments(recitId)),
            onQuickRound: () => open(QuickRoundPage.routeName),
          );
        }
        return _RevisionView(
          start: start,
          onStart: () => open(RevisionGamePage.routeName),
        );
      },
    );
  }
}

class _RevisionView extends StatelessWidget {
  final _RevisionStart start;
  final VoidCallback onStart;

  const _RevisionView({required this.start, required this.onStart});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final texts = start.texts;
    final inProgress = start.inProgress;
    final remaining = inProgress == null
        ? start.due.length
        : inProgress.queue.length - inProgress.position;
    final empty = remaining == 0;

    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          // The header scrolls with the cards: a large system font
          // leaves room for both.
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  color: c.revisionBand,
                  child: SafeArea(
                    bottom: false,
                    child: QuizColumn(
                      padding: const EdgeInsets.fromLTRB(8, 4, 20, 24),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              IconButton(
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                icon: Icon(
                                  Icons.close_rounded,
                                  color: c.inkSecondary,
                                ),
                                tooltip: MaterialLocalizations.of(
                                  context,
                                ).closeButtonTooltip,
                              ),
                              Expanded(
                                child: Text(
                                  texts.of(QuizTextKeys.jeuxRevisionTitre),
                                  style: QuizTextStyles.poppins(
                                    size: 18,
                                    weight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                              Flexible(
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  heightFactor: 1,
                                  child: QuizPill(
                                    text: texts.of(
                                      QuizTextKeys.jeuxRevisionARevoir,
                                      {'n': remaining},
                                    ),
                                    background: c.surface,
                                    foreground: c.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (empty)
                            QuizEmblem(
                              icon: Icons.check_rounded,
                              size: 96,
                              background: c.success,
                              foreground: c.onFill,
                            )
                          else
                            Container(
                              width: 96,
                              height: 96,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.goldSoft,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: c.goldStroke,
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                '$remaining',
                                style: QuizTextStyles.poppins(
                                  size: 40,
                                  weight: FontWeight.w800,
                                  color: c.goldInk,
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          Text(
                            empty
                                ? texts.of(QuizTextKeys.etatsVidesRevisionTitre)
                                : remaining == 1
                                ? texts.of(QuizTextKeys.jeuxRevisionAttendUne)
                                : texts.of(QuizTextKeys.jeuxRevisionAttendent, {
                                    'n': remaining,
                                  }),
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 24,
                              weight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              empty
                                  ? texts.of(
                                      QuizTextKeys.etatsVidesRevisionTexte,
                                    )
                                  : _context(texts),
                              textAlign: TextAlign.center,
                              style: QuizTextStyles.poppins(
                                size: 14,
                                color: c.inkSecondary,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                QuizColumn(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (empty && start.nextDue != null)
                        Text(
                          texts.of(QuizTextKeys.etatsVidesRevisionProchaine, {
                            'jour': quizDayName(
                              start.nextDue!,
                              start.today,
                              texts.language,
                            ),
                            'n': start.nextDueCount,
                          }),
                          key: const ValueKey('next-revision'),
                          textAlign: TextAlign.center,
                          style: QuizTextStyles.poppins(
                            size: 15,
                            weight: FontWeight.w600,
                            color: c.onGold,
                          ),
                        ),
                      for (final card in start.due) ...[
                        _CardRow(card: card, texts: texts, today: start.today),
                        const SizedBox(height: 12),
                      ],
                      if (!empty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                texts.of(QuizTextKeys.jeuxRevisionPaliers),
                                style: QuizTextStyles.poppins(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: c.ink,
                                ),
                              ),
                              const SizedBox(height: 14),
                              ReviewStepsTrack(
                                labels: [
                                  for (final days
                                      in start.rules.reviewStepsDays)
                                    texts.of(
                                      QuizTextKeys.jeuxRevisionPalierJours,
                                      {'n': days},
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!empty)
            SafeArea(
              top: false,
              child: QuizColumn(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: QuizPrimaryButton(
                  key: const ValueKey('start-revision'),
                  label: texts.of(QuizTextKeys.jeuxCommencerRevision),
                  icon: Icons.play_arrow_rounded,
                  tone: QuizButtonTone.revision,
                  onPressed: onStart,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// « Tu les avais manquées mardi. … », from the most recent mistake.
  String _context(QuizTexts texts) {
    final days = [
      for (final card in start.due)
        if (card.lastWrongDate != null) card.lastWrongDate!,
    ]..sort();
    if (days.isEmpty) return '';
    final day = quizDayName(days.last, start.today, texts.language);
    return start.due.length == 1
        ? texts.of(QuizTextKeys.jeuxRevisionManqueeUne, {'jour': day})
        : texts.of(QuizTextKeys.jeuxRevisionManquees, {'jour': day});
  }
}

/// A due card, neutral: the revision badge, the game and the day it was
/// missed. Never the question nor the prophet before the answer.
class _CardRow extends StatelessWidget {
  final ReviewCard card;
  final QuizTexts texts;
  final LocalDate today;

  const _CardRow({
    required this.card,
    required this.texts,
    required this.today,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final missed = card.lastWrongDate;
    return Container(
      key: ValueKey('due-${card.key.value}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Text(
            texts.of(QuizTextKeys.questionRevisionArabe),
            textDirection: TextDirection.rtl,
            style: QuizTextStyles.arabic(
              size: 22,
              color: c.onGold,
            ).copyWith(height: 1.3),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texts.of(QuizTextKeys.jeuxRecitsTitre).toUpperCase(),
                  style: QuizTextStyles.poppins(
                    size: 12,
                    weight: FontWeight.w700,
                    color: c.onGold,
                  ),
                ),
                if (missed != null)
                  Text(
                    texts.of(QuizTextKeys.jeuxRevisionLigneManquee, {
                      'jour': quizDayName(missed, today, texts.language),
                    }),
                    style: QuizTextStyles.poppins(size: 14, color: c.ink),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
