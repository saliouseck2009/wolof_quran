import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/usecases/quiz/collection_usecases.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import 'manche_page.dart';
import 'quick_round_page.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';

/// FunCollQ: ten names of surahs and their meaning, then the summary of a
/// quick round.
class CollectionGamePage extends StatelessWidget {
  static const String routeName = '/quiz-collection-jeu';

  const CollectionGamePage({super.key, this.surah, this.services});

  /// Starts with the name of this surah.
  final int? surah;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(QuizSession, QuizResources, SurahCollection)>(
      load: () async => (
        await services.startCollection!(surah: surah),
        await services.resources(),
        (await services.collection!())!,
      ),
      builder: (context, value, _) {
        final (session, resources, collection) = value;
        return BlocProvider(
          create: (_) => QuizGameCubit(
            session,
            record: services.recordAnswer,
            saveHelp: services.saveHelp,
            clock: services.clock,
          ),
          child: _CollectionGame(
            resources: resources,
            collection: collection,
            resumable: surah == null,
          ),
        );
      },
    );
  }
}

class _CollectionGame extends StatelessWidget {
  const _CollectionGame({
    required this.resources,
    required this.collection,
    required this.resumable,
  });

  /// A training started from a surah's page always starts again with that
  /// surah: leaving it promises no resume.
  final bool resumable;

  final QuizResources resources;
  final SurahCollection collection;

  @override
  Widget build(BuildContext context) {
    final texts = resources.texts;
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
            helpsEnabled: false,
            vibrations: resources.vibrations,
            sounds: resources.sounds,
            cardLabel: (_) => texts.of(QuizTextKeys.collectionQuestionSens),
            cardArabic: (item) => _arabic(item, texts),
            // The surah as the questions write it.
            reference: (item) =>
                '${collection.of(item.link.surah).name} · '
                '${item.link.surah}:${item.link.ayah}',
          ),
          onClose: () => _confirmQuit(context, texts),
        ),
      ),
    );
  }

  /// The Arabic name only when the question already names the surah.
  String _arabic(QuizItem item, QuizTexts texts) =>
      item.context['names_surah'] == 'true'
      ? quran.getSurahNameArabic(surahFactOf(item).$1)
      : texts.of(QuizTextKeys.collectionQuestionArabe);

  Future<void> _confirmQuit(BuildContext context, QuizTexts texts) async {
    if (!resumable) return Navigator.of(context).pop();
    final session = context.read<QuizGameCubit>().state.session;
    final stop = await showQuizSheetForQuit(context, session, texts);
    if (stop == true && context.mounted) Navigator.of(context).pop();
  }
}
