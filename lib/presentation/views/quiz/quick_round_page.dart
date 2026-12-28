import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/quiz_emblem.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'manche_bilan_page.dart';
import 'manche_page.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';

/// Manche rapide: 3 questions at random, from every story or from one,
/// with the screens of a round but no stars nor unlocking.
class QuickRoundPage extends StatelessWidget {
  static const String routeName = '/quiz-rapide';

  final QuickRoundArguments arguments;
  final QuizServices? services;

  const QuickRoundPage({
    super.key,
    this.arguments = const QuickRoundArguments(),
    this.services,
  });

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(QuizSession, QuizResources)>(
      load: () async => (
        await services.startQuickRound(
          recitId: arguments.recitId,
          excludeQuestionId: arguments.excludeQuestionId,
        ),
        await services.resources(),
      ),
      builder: (context, value, _) {
        final (session, resources) = value;
        return BlocProvider(
          create: (_) => QuizGameCubit(
            session,
            record: services.recordAnswer,
            saveHelp: services.saveHelp,
            clock: services.clock,
          ),
          child: _QuickRound(resources: resources),
        );
      },
    );
  }
}

class _QuickRound extends StatelessWidget {
  final QuizResources resources;

  const _QuickRound({required this.resources});

  @override
  Widget build(BuildContext context) {
    final texts = resources.texts;
    final catalog = resources.catalog;
    String recitIdOf(QuizItem? item) => item?.context['recit_id'] ?? '';

    return BlocListener<QuizGameCubit, QuizGameState>(
      listenWhen: (previous, current) =>
          previous.phase != current.phase &&
          current.phase == QuizGamePhase.finished,
      listener: (context, state) => Navigator.of(context).pushReplacementNamed(
        QuickRoundEndPage.routeName,
        arguments: QuickRoundEndArguments(state.session),
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmQuit(context, texts);
        },
        child: QuizQuestionView(
          texts: texts,
          verses: resources.verses,
          chrome: QuizQuestionChrome(
            helpsEnabled: resources.helpsEnabled,
            vibrations: resources.vibrations,
            sounds: resources.sounds,
            cardLabel: (state) => texts.of(QuizTextKeys.questionCarteRecit, {
              'prophete': catalog.recit(recitIdOf(state.item))?.character ?? '',
              'n': state.number,
              'total': state.session.activeItemIndices.length,
            }),
            cardArabic: (item) => catalog.recit(recitIdOf(item))?.nameAr ?? '',
          ),
          onClose: () => _confirmQuit(context, texts),
        ),
      ),
    );
  }

  /// The same pause sheet as a round: the quick round is kept.
  Future<void> _confirmQuit(BuildContext context, QuizTexts texts) async {
    final session = context.read<QuizGameCubit>().state.session;
    final stop = await showQuizSheetForQuit(context, session, texts);
    if (stop == true && context.mounted) Navigator.of(context).pop();
  }
}

/// The short summary of a quick round.
class QuickRoundEndPage extends StatelessWidget {
  static const String routeName = '/quiz-rapide-fin';

  final QuizSession session;
  final QuizServices? services;

  const QuickRoundEndPage({super.key, required this.session, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<QuizTexts>(
      load: services.textsRepository.texts,
      builder: (context, texts, _) => QuizStage.result(
        child: _QuickRoundEnd(session: session, texts: texts),
      ),
    );
  }
}

class _QuickRoundEnd extends StatelessWidget {
  final QuizSession session;
  final QuizTexts texts;

  const _QuickRoundEnd({required this.session, required this.texts});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final result = session.result;
    final total = session.activeItemIndices.length;
    final found = (result?.alone ?? 0) + (result?.withHelp ?? 0);
    final wrong = result?.wrong ?? 0;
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
                    const EdgeInsets.fromLTRB(20, 32, 20, 12),
                  ),
                  children: [
                    Text(
                      texts
                          .of(
                            session.kind == QuizSessionKind.collection
                                ? QuizTextKeys.jeuxCollectionTitre
                                : QuizTextKeys.jeuxMancheRapideTitre,
                          )
                          .toUpperCase(),
                      textAlign: TextAlign.center,
                      style: QuizTextStyles.poppins(
                        size: 13,
                        weight: FontWeight.w700,
                        color: c.goldSoft,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: QuizStep.pop(
                        order: 1,
                        child: QuizEmblem(
                          icon: session.kind == QuizSessionKind.collection
                              ? Icons.grid_view_rounded
                              : Icons.bolt_rounded,
                          size: 96,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    QuizStep(
                      order: 3,
                      child: Text(
                        total == 1
                            ? texts.of(QuizTextKeys.bilansRapideScoreUne, {
                                'n': found,
                              })
                            : texts.of(QuizTextKeys.bilansRapideScore, {
                                'n': found,
                                'total': total,
                              }),
                        textAlign: TextAlign.center,
                        style: QuizTextStyles.poppins(
                          size: 26,
                          weight: FontWeight.w800,
                          color: c.onFill,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    QuizStep(
                      order: 4,
                      child: Text(
                        wrong == 0
                            ? texts.of(QuizTextKeys.bilansRapideTexteParfait)
                            : texts.of(QuizTextKeys.bilansRapideTexte),
                        textAlign: TextAlign.center,
                        style: QuizTextStyles.poppins(
                          size: 15,
                          color: c.onGreenSoft,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    QuizStep(
                      order: 6,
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
                              value: wrong,
                              label: texts.of(QuizTextKeys.bilansARevoir),
                              color: QuizColors.coral,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              QuizColumn(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: QuizPrimaryButton(
                  label: texts.of(QuizTextKeys.bilansTerminer),
                  tone: QuizButtonTone.gold,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
