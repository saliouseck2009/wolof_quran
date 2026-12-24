import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_sheet.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'manche_bilan_page.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';

/// A round of a story: resumes the game in progress or starts one, plays
/// it with the question engine, then opens its summary.
class MancheGamePage extends StatelessWidget {
  static const String routeName = '/quiz-manche';

  final String mancheId;
  final QuizServices? services;

  const MancheGamePage({super.key, required this.mancheId, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(QuizSession, QuizResources)>(
      load: () async =>
          (await services.startManche(mancheId), await services.resources()),
      builder: (context, value, _) {
        final (session, resources) = value;
        return BlocProvider(
          create: (_) => QuizGameCubit(
            session,
            record: services.recordAnswer,
            saveHelp: services.saveHelp,
            clock: services.clock,
          ),
          child: _MancheGame(resources: resources, services: services),
        );
      },
    );
  }
}

class _MancheGame extends StatelessWidget {
  final QuizResources resources;
  final QuizServices services;

  const _MancheGame({required this.resources, required this.services});

  @override
  Widget build(BuildContext context) {
    final texts = resources.texts;
    final catalog = resources.catalog;
    final session = context.read<QuizGameCubit>().state.session;
    final recit = catalog.recit(session.items.first.context['recit_id'] ?? '');
    final character = recit?.character ?? '';

    return BlocListener<QuizGameCubit, QuizGameState>(
      listenWhen: (previous, current) =>
          previous.phase != current.phase &&
          current.phase == QuizGamePhase.finished,
      listener: (context, state) => Navigator.of(context).pushReplacementNamed(
        MancheBilanPage.routeName,
        arguments: MancheBilanArguments(state.session),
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
              'prophete': character,
              'n': state.number,
              'total': state.session.activeItemIndices.length,
            }),
            cardArabic: (_) => recit?.nameAr ?? '',
          ),
          onClose: () => _confirmQuit(context, texts),
        ),
      ),
    );
  }

  /// FunQuitManche: everything is kept, the round resumes at the next
  /// unanswered question.
  Future<void> _confirmQuit(BuildContext context, QuizTexts texts) async {
    final session = context.read<QuizGameCubit>().state.session;
    final stop = await showQuizSheetForQuit(context, session, texts);
    if (stop == true && context.mounted) Navigator.of(context).pop();
  }
}

/// Opens FunQuitManche; true when the player stops for now.
Future<bool?> showQuizSheetForQuit(
  BuildContext context,
  QuizSession session,
  QuizTexts texts, {
  String? progress,
  String? continueLabel,
}) => showQuizSheet<bool>(
  context: context,
  builder: (sheetContext) => QuitMancheSheet(
    session: session,
    texts: texts,
    progress: progress,
    continueLabel: continueLabel,
  ),
);

/// FunQuitManche.
class QuitMancheSheet extends StatelessWidget {
  final QuizSession session;
  final QuizTexts texts;

  /// Where the player is, instead of the right answers kept and the
  /// question to resume at.
  final String? progress;

  /// « Continuer la manche » by default.
  final String? continueLabel;

  const QuitMancheSheet({
    super.key,
    required this.session,
    required this.texts,
    this.progress,
    this.continueLabel,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final kept = session.correctAnswers;
    final resumeAt = (session.position + 1).clamp(1, session.queue.length);

    Widget bullet(Color color, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: QuizTextStyles.poppins(size: 14, color: c.ink),
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          texts.of(QuizTextKeys.dialoguesQuitterMancheTitre),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 22,
            weight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          texts.of(QuizTextKeys.dialoguesQuitterMancheTexte),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(size: 15, color: c.inkSecondary),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              if (progress case final progress?)
                bullet(c.success, progress)
              else if (kept > 0)
                bullet(
                  c.success,
                  texts.of(QuizTextKeys.dialoguesQuitterMancheGardees, {
                    'n': kept,
                  }),
                ),
              if (progress == null)
                bullet(
                  c.goldDeep,
                  texts.of(QuizTextKeys.dialoguesQuitterMancheReprise, {
                    'q': resumeAt,
                    'total': session.queue.length,
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        QuizPrimaryButton(
          label:
              continueLabel ?? texts.of(QuizTextKeys.dialoguesContinuerManche),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        const SizedBox(height: 6),
        QuizTextButton(
          label: texts.of(QuizTextKeys.dialoguesArreterPourLInstant),
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}
