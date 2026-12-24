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
import 'revision_cue.dart';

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
            child: _RevisionQuestion(resources: resources),
          ),
        );
      },
    );
  }
}

class _RevisionQuestion extends StatefulWidget {
  const _RevisionQuestion({required this.resources});

  final QuizResources resources;

  @override
  State<_RevisionQuestion> createState() => _RevisionQuestionState();
}

class _RevisionQuestionState extends State<_RevisionQuestion> {
  final ValueNotifier<bool> answerReady = ValueNotifier(true);

  @override
  void dispose() {
    answerReady.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resources = widget.resources;
    final texts = resources.texts;
    return QuizQuestionView(
      texts: texts,
      verses: resources.verses,
      chrome: QuizQuestionChrome(
        helpsEnabled: resources.helpsEnabled,
        vibrations: resources.vibrations,
        sounds: resources.sounds,
        answerEnabled: answerReady,
        cardLabel: (_) => texts.of(QuizTextKeys.questionRevisionLabel),
        cardArabic: (_) => texts.of(QuizTextKeys.questionRevisionArabe),
        questionLead: (_, item) =>
            item.game == 'recits' || item.game == 'sourates'
            ? null
            : RevisionCue(
                key: ValueKey('revision-cue-${item.questionId}'),
                item: item,
                texts: texts,
                onAnswerReady: (ready) {
                  if (mounted) answerReady.value = ready;
                },
              ),
        tone: QuizCardTone.revision,
      ),
      onClose: () => Navigator.of(context).pop(),
    );
  }
}
