import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/usecases/quiz/recit_overview_usecase.dart';
import '../../widgets/quiz/arabic_name.dart';
import '../../widgets/quiz/quiz_emblem.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'manche_page.dart';
import 'medal_pages.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'reminder_sheet.dart';

/// FunBilan and, after the last round of a story, FunBilanFin (without
/// « Recevoir ma médaille »: medals come later, V13).
class MancheBilanPage extends StatelessWidget {
  static const String routeName = '/quiz-manche-bilan';

  final QuizSession session;
  final QuizServices? services;

  const MancheBilanPage({super.key, required this.session, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    final recitId = session.items.first.context['recit_id'] ?? '';
    return QuizLoading<(RecitOverview, QuizTexts)>(
      load: () async => (
        await services.recitOverview(recitId),
        await services.textsRepository.texts(),
      ),
      builder: (context, value, _) => _OfferReminderOnce(
        services: services,
        texts: value.$2,
        child: QuizStage.result(
          child: _BilanView(
            session: session,
            overview: value.$1,
            texts: value.$2,
          ),
        ),
      ),
    );
  }
}

/// FunRappel is offered once, over the summary of the first round played
/// to its end.
class _OfferReminderOnce extends StatefulWidget {
  final QuizServices services;
  final QuizTexts texts;
  final Widget child;

  const _OfferReminderOnce({
    required this.services,
    required this.texts,
    required this.child,
  });

  @override
  State<_OfferReminderOnce> createState() => _OfferReminderOnceState();
}

class _OfferReminderOnceState extends State<_OfferReminderOnce> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _offer());
  }

  Future<void> _offer() async {
    final settings = await widget.services.settings.settings();
    if (settings.reminderOffered || settings.reminderEnabled || !mounted) {
      return;
    }
    await showReminderSheet(
      context,
      services: widget.services,
      texts: widget.texts,
      offer: true,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _BilanView extends StatelessWidget {
  final QuizSession session;
  final RecitOverview overview;
  final QuizTexts texts;

  const _BilanView({
    required this.session,
    required this.overview,
    required this.texts,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final recit = overview.recit;
    final result = session.result;
    final stars = result?.stars ?? 0;
    final round = overview.manches.firstWhere(
      (m) => m.manche.id == session.ref,
      orElse: () => overview.manches.first,
    );
    final number = round.manche.number;
    final total = overview.manches.length;
    final isLast = number == total;
    final following = overview.manches
        .where((m) => m.manche.number == number + 1)
        .firstOrNull;

    return Scaffold(
      backgroundColor: c.greenDark,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: QuizLayout.padding(
                    context,
                    const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  ),
                  children: [
                    Text(
                      (isLast
                              ? texts.of(QuizTextKeys.bilansBilanTitreFin, {
                                  'prophete': recit.character,
                                  'm': number,
                                  'total': total,
                                })
                              : texts.of(QuizTextKeys.bilansBilanTitreManche, {
                                  'prophete': recit.character,
                                  'm': number,
                                }))
                          .toUpperCase(),
                      textAlign: TextAlign.center,
                      style: QuizTextStyles.poppins(
                        size: 13,
                        weight: FontWeight.w700,
                        color: c.goldSoft,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      key: const ValueKey('bilan-stars'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var s = 1; s <= 3; s++)
                          Padding(
                            padding: EdgeInsets.only(bottom: s == 2 ? 24 : 0),
                            child: QuizStep.pop(
                              order: 2 * s - 1,
                              child: Icon(
                                s <= stars
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: s == 2 ? 76 : 56,
                                color: s <= stars
                                    ? c.gold
                                    : c.onGreenSoft.withValues(alpha: 0.5),
                                semanticLabel: s == 1 ? '$stars / 3' : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    QuizStep(
                      order: 5,
                      child: Text(
                        texts.of(
                          isLast
                              ? QuizTextKeys.bilansRecitTermine
                              : QuizTextKeys.bilansMancheReussie,
                        ),
                        textAlign: TextAlign.center,
                        style: QuizTextStyles.poppins(
                          size: 30,
                          weight: FontWeight.w800,
                          color: c.onFill,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    // No sentence per round in the content: a generic one.
                    QuizStep(
                      order: 6,
                      child: QuizMessageCard(
                        text: texts.of(
                          isLast
                              ? QuizTextKeys.messagesRecitFini
                              : QuizTextKeys.messagesMancheFinie,
                          {'prophete': recit.character},
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    QuizStep(
                      order: 7,
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            BilanCount(
                              value: result?.alone ?? 0,
                              label: texts.of(QuizTextKeys.bilansTrouveesSeul),
                              color: c.successOnDark,
                            ),
                            const SizedBox(width: 10),
                            BilanCount(
                              value: result?.withHelp ?? 0,
                              label: texts.of(QuizTextKeys.bilansAvecIndice),
                              color: c.goldSoft,
                            ),
                            const SizedBox(width: 10),
                            BilanCount(
                              value: result?.wrong ?? 0,
                              label: texts.of(QuizTextKeys.bilansARevoir),
                              color: QuizColors.coral,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    QuizStep(
                      order: 8,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: c.onFill.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: c.goldSoft.withValues(
                                alpha: 0.6,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(5),
                                child: ArabicName(
                                  recit.nameAr,
                                  size: 16,
                                  color: c.goldInk,
                                  stacked: true,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    overview.finishedCount == 1
                                        ? texts.of(
                                            QuizTextKeys
                                                .bilansMedailleProgressionUne,
                                            {
                                              'prophete': recit.character,
                                              'total': total,
                                            },
                                          )
                                        : texts.of(
                                            QuizTextKeys
                                                .bilansMedailleProgression,
                                            {
                                              'prophete': recit.character,
                                              'm': overview.finishedCount,
                                              'total': total,
                                            },
                                          ),
                                    style: QuizTextStyles.poppins(
                                      size: 15,
                                      weight: FontWeight.w700,
                                      color: c.onFill,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  QuizBar(
                                    value: overview.finishedCount / total,
                                    height: 7,
                                    color: c.gold,
                                    track: c.onFill.withValues(alpha: 0.15),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              QuizColumn(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  children: [
                    if (overview.finishedCount == total)
                      QuizPrimaryButton(
                        key: const ValueKey('receive-medal'),
                        label: texts.of(QuizTextKeys.bilansRecevoirMedaille),
                        icon: Icons.emoji_events_outlined,
                        tone: QuizButtonTone.gold,
                        onPressed: () =>
                            Navigator.of(context).pushReplacementNamed(
                              MedalUnlockPage.routeName,
                              arguments: MedalArguments(recit.id),
                            ),
                      )
                    else if (!isLast && following != null)
                      QuizPrimaryButton(
                        key: const ValueKey('next-manche'),
                        label: texts.of(QuizTextKeys.bilansMancheSuivante, {
                          'm': following.manche.number,
                          'titre': following.manche.title,
                        }),
                        icon: Icons.play_arrow_rounded,
                        tone: QuizButtonTone.gold,
                        onPressed: () =>
                            Navigator.of(context).pushReplacementNamed(
                              MancheGamePage.routeName,
                              arguments: MancheArguments(following.manche.id),
                            ),
                      ),
                    QuizTextButton(
                      label: texts.of(QuizTextKeys.bilansRetourQuiz),
                      color: c.onFill,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BilanCount extends StatelessWidget {
  final int value;
  final String label;
  final Color color;

  const BilanCount({
    super.key,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: c.onFill.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            QuizCount(
              value: value,
              order: 7,
              builder: (_, shown) => Text(
                '$shown',
                style: QuizTextStyles.poppins(
                  size: 26,
                  weight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 12, color: c.onGreenSoft),
            ),
          ],
        ),
      ),
    );
  }
}
