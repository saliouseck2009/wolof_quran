import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/quiz/quiz_text_keys.dart';
import '../../../core/navigation/quiz_arguments.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/quiz_story_card.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';
import 'revision_end_page.dart';

/// FunRevQ: the revision played with the question engine, under a neutral
/// band (« مراجعة », « RÉVISION »). Closing keeps the revision for later.
class RevisionGamePage extends StatelessWidget {
  static const String routeName = '/quiz-revision-game';

  final QuizServices? services;

  const RevisionGamePage({super.key, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(QuizSession?, QuizResources)>(
      load: () async =>
          (await services.startRevision(), await services.resources()),
      builder: (context, value, _) {
        final (session, resources) = value;
        if (session == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) Navigator.of(context).maybePop();
          });
          return const SizedBox.shrink();
        }
        final texts = resources.texts;
        return BlocProvider(
          create: (_) => QuizGameCubit(
            session,
            record: services.recordAnswer,
            saveHelp: services.saveHelp,
            clock: services.clock,
          ),
          child: BlocListener<QuizGameCubit, QuizGameState>(
            listenWhen: (previous, current) =>
                previous.phase != current.phase &&
                current.phase == QuizGamePhase.finished,
            listener: (context, state) =>
                Navigator.of(context).pushReplacementNamed(
                  RevisionEndPage.routeName,
                  arguments: RevisionEndArguments(state.session),
                ),
            child: QuizQuestionView(
              texts: texts,
              verses: resources.verses,
              chrome: QuizQuestionChrome(
                helpsEnabled: resources.helpsEnabled,
                vibrations: resources.vibrations,
                cardLabel: (_) => texts.of(QuizTextKeys.questionRevisionLabel),
                cardArabic: (_) => texts.of(QuizTextKeys.questionRevisionArabe),
                tone: QuizCardTone.revision,
                segmented: false,
              ),
              onClose: () => Navigator.of(context).pop(),
            ),
          ),
        );
      },
    );
  }
}
