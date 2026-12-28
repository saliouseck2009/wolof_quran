import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/reading/local_date.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/recit_overview_usecase.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_pill.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quiz_day_format.dart';

/// FunRevVide: nothing to review today, the next revision, and what to do
/// meanwhile (continue the story in progress, a quick round).
///
/// The next revision shows its day and count but no example question: as
/// in FunRev, a missed question would give away the answer of a revision.
class RevisionEmptyView extends StatelessWidget {
  final QuizTexts texts;
  final LocalDate today;
  final LocalDate? nextDue;
  final int nextDueCount;
  final RecitOverview? inProgressRecit;
  final void Function(String recitId) onContinueRecit;
  final VoidCallback onQuickRound;

  const RevisionEmptyView({
    super.key,
    required this.texts,
    required this.today,
    required this.nextDue,
    required this.nextDueCount,
    required this.inProgressRecit,
    required this.onContinueRecit,
    required this.onQuickRound,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final nextDue = this.nextDue;
    final recit = inProgressRecit;
    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: c.revisionBand,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(32),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: QuizColumn(
                      padding: const EdgeInsets.fromLTRB(8, 4, 16, 30),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              IconButton(
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                icon: Icon(
                                  Icons.close_rounded,
                                  color: c.brownInk,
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
                                      {'n': 0},
                                    ),
                                    background: c.surface,
                                    foreground: c.onSuccess,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: 110,
                            height: 110,
                            decoration: BoxDecoration(
                              color: c.success,
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: [
                                BoxShadow(
                                  color: c.successDeep,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              color: c.onFill,
                              size: 64,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            texts.of(QuizTextKeys.etatsVidesRevisionTitre),
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 26,
                              weight: FontWeight.w800,
                              color: c.ink,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              texts.of(QuizTextKeys.etatsVidesRevisionTexte),
                              textAlign: TextAlign.center,
                              style: QuizTextStyles.poppins(
                                size: 15,
                                height: 1.5,
                                color: c.onHint,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                QuizColumn(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (nextDue != null) ...[
                        _NextRevision(
                          key: const ValueKey('next-revision'),
                          texts: texts,
                          day: nextDue,
                          today: today,
                          count: nextDueCount,
                        ),
                        const SizedBox(height: 18),
                      ],
                      Text(
                        texts.of(QuizTextKeys.etatsVidesRevisionEnAttendant),
                        style: QuizTextStyles.poppins(
                          size: 14,
                          weight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (recit != null) ...[
                        _Suggestion(
                          arabic: recit.recit.nameAr,
                          title: texts.of(
                            QuizTextKeys.etatsVidesRevisionContinuer,
                            {'prophete': recit.recit.character},
                          ),
                          subtitle: texts
                              .of(QuizTextKeys.jeuxRecitsEnCoursManche, {
                                'm': recit.next.manche.number,
                                'titre': recit.next.manche.title,
                              }),
                          onTap: () => onContinueRecit(recit.recit.id),
                        ),
                        const SizedBox(height: 12),
                      ],
                      _Suggestion(
                        arabic: texts.of(
                          QuizTextKeys.etatsVidesRevisionMancheRapideAr,
                        ),
                        title: texts.of(
                          QuizTextKeys.etatsVidesRevisionMancheRapide,
                        ),
                        subtitle: texts.of(
                          QuizTextKeys.jeuxMancheRapideSousTitre,
                        ),
                        onTap: onQuickRound,
                      ),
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
                label: texts.of(QuizTextKeys.bilansRetourQuiz),
                tone: QuizButtonTone.revision,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextRevision extends StatelessWidget {
  final QuizTexts texts;
  final LocalDate day;
  final LocalDate today;
  final int count;

  const _NextRevision({
    super.key,
    required this.texts,
    required this.day,
    required this.today,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final weekday = quizWeekdayShort(day, texts.language);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: c.revisionBand,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  weekday,
                  style: QuizTextStyles.poppins(
                    size: 10,
                    weight: FontWeight.w700,
                    color: c.onGold,
                  ),
                ),
                Text(
                  '${day.day}',
                  style: QuizTextStyles.poppins(
                    size: 18,
                    weight: FontWeight.w800,
                    color: c.brownInk,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texts.of(QuizTextKeys.etatsVidesRevisionProchaineTitre, {
                    'jour': quizDayName(day, today, texts.language),
                  }),
                  style: QuizTextStyles.poppins(
                    weight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                Text(
                  count == 1
                      ? texts.of(
                          QuizTextKeys.etatsVidesRevisionProchaineNombreUne,
                        )
                      : texts.of(
                          QuizTextKeys.etatsVidesRevisionProchaineNombre,
                          {'n': count},
                        ),
                  style: QuizTextStyles.poppins(size: 13, color: c.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Suggestion extends StatelessWidget {
  final String arabic;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _Suggestion({
    required this.arabic,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(color: c.warmShadow, offset: const Offset(0, 3)),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                child: Text(
                  arabic,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: QuizTextStyles.arabic(
                    size: 24,
                    color: c.green,
                  ).copyWith(height: 1.3),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: QuizTextStyles.poppins(
                        size: 15,
                        weight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: QuizTextStyles.poppins(
                        size: 12.5,
                        color: c.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.inkSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
