import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/reading/local_date.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import '../../../domain/entities/quiz/progress/review_card.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/recits_catalog.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../widgets/quiz/arabic_name.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/review_steps_track.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

class _RevisionEnd {
  final QuizTexts texts;
  final RecitsCatalog catalog;
  final Map<String, ReviewCard?> cards;
  final LocalDate today;

  const _RevisionEnd({
    required this.texts,
    required this.catalog,
    required this.cards,
    required this.today,
  });
}

/// FunRevFin: after the answers, everything is shown: Arabic name,
/// question, right answer, step reached and next revision.
class RevisionEndPage extends StatelessWidget {
  static const String routeName = '/quiz-revision-end';

  final QuizSession session;
  final QuizServices? services;

  const RevisionEndPage({super.key, required this.session, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<_RevisionEnd>(
      load: () async => _RevisionEnd(
        texts: await services.textsRepository.texts(),
        catalog: await services.recits.catalog(),
        cards: {
          for (final item in session.items)
            item.knowledgeKey.value: await services.progress.card(
              item.knowledgeKey,
            ),
        },
        today: services.clock.today(),
      ),
      builder: (context, end, _) => QuizStage.result(
        child: _RevisionEndView(session: session, end: end),
      ),
    );
  }
}

class _RevisionEndView extends StatelessWidget {
  final QuizSession session;
  final _RevisionEnd end;

  const _RevisionEndView({required this.session, required this.end});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final texts = end.texts;
    final active = session.activeItemIndices;
    final total = active.length;
    final found = active
        .where((i) => session.firstOutcomes[i]?.isCorrect ?? false)
        .length;
    final title = found == total
        ? (total == 1
              ? texts.of(QuizTextKeys.bilansRevisionFinTitreUne)
              : texts.of(QuizTextKeys.bilansRevisionFinTitre, {'n': total}))
        : texts.of(QuizTextKeys.bilansRevisionFinTitrePartiel, {
            'n': found,
            'total': total,
          });

    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          // Under the clock, whatever scrolls below.
          Container(
            width: double.infinity,
            height: MediaQuery.paddingOf(context).top,
            color: c.revisionBand,
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  width: double.infinity,
                  color: c.revisionBand,
                  child: QuizColumn(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: Column(
                      children: [
                        QuizStep.pop(
                          order: 0,
                          child: CircleAvatar(
                            radius: 40,
                            backgroundColor: c.revisionHeader,
                            child: Icon(
                              found == total
                                  ? Icons.check_rounded
                                  : Icons.replay_rounded,
                              size: 44,
                              color: c.onFill,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        QuizStep(
                          order: 2,
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 24,
                              weight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        QuizStep(
                          order: 3,
                          child: Text(
                            texts.of(QuizTextKeys.bilansRevisionFinTexte),
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 14,
                              color: c.inkSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                QuizColumn(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (row, i) in active.indexed) ...[
                        QuizStep(
                          order: 4 + row,
                          child: _ItemCard(
                            item: session.items[i],
                            outcome: session.firstOutcomes[i],
                            card:
                                end.cards[session.items[i].knowledgeKey.value],
                            end: end,
                            steps: session.rules.reviewStepsDays,
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: QuizColumn(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: QuizPrimaryButton(
                label: texts.of(QuizTextKeys.bilansTerminer),
                tone: QuizButtonTone.revision,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final QuizItem item;
  final AnswerOutcome? outcome;
  final ReviewCard? card;
  final _RevisionEnd end;
  final List<int> steps;

  const _ItemCard({
    required this.item,
    required this.outcome,
    required this.card,
    required this.end,
    required this.steps,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final texts = end.texts;
    final recit = end.catalog.recit(item.context['recit_id'] ?? '');
    final card = this.card;
    final String next;
    if (card == null) {
      next = '';
    } else if (card.mastered) {
      next = texts.of(QuizTextKeys.bilansRevisionMaitrisee);
    } else {
      final days = end.today.daysUntil(card.dueDate);
      next = days <= 1
          ? texts.of(QuizTextKeys.bilansRevisionProchaineDemain)
          : texts.of(QuizTextKeys.bilansRevisionProchaineDans, {'n': days});
    }

    return Container(
      key: ValueKey('end-${item.knowledgeKey.value}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (recit != null) ...[
                ArabicName(
                  recit.nameAr,
                  size: 26,
                  color: c.onGold,
                  maxWidth: 96,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      frenchSpaces(item.question),
                      style: QuizTextStyles.poppins(
                        size: 13.5,
                        color: c.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.correctChoice.text,
                      style: QuizTextStyles.poppins(
                        size: 16,
                        weight: FontWeight.w700,
                        color: outcome == AnswerOutcome.wrong
                            ? c.onError
                            : c.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (card != null) ...[
            const SizedBox(height: 14),
            ReviewStepsTrack(
              labels: [
                for (final days in steps)
                  texts.of(QuizTextKeys.jeuxRevisionPalierJours, {'n': days}),
              ],
              current: card.stepIndex,
              mastered: card.mastered,
            ),
            const SizedBox(height: 10),
            Text(
              next,
              style: QuizTextStyles.poppins(
                size: 13,
                weight: FontWeight.w700,
                color: c.onGold,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
