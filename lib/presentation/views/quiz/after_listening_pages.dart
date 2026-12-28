import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/listening_passage.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/recits_catalog.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../surah_audio_list_page.dart';
import 'after_listening_services.dart';
import 'manche_page.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';
import 'recit_page.dart';
import 'revision_cue.dart';

/// FunLecteur: the « Après l'écoute » card over the tafsir player. Nothing
/// when the quiz is not set up or no passage waits. The tafsir is never
/// paused by the card.
class AfterListeningCard extends StatefulWidget {
  const AfterListeningCard({
    super.key,
    required this.surah,
    this.services,
    this.quiz,
  });

  /// The surah of the player: a passage of another one stays on the quiz
  /// home tile.
  final int? surah;
  final AfterListeningServices? services;
  final QuizServices? quiz;

  /// Passages put aside with « Plus tard » during this app session: they
  /// stay on the quiz home tile.
  static final Set<String> dismissed = {};

  @override
  State<AfterListeningCard> createState() => _AfterListeningCardState();
}

class _AfterListeningCardState extends State<AfterListeningCard> {
  Future<QuizTexts>? _texts;

  AfterListeningServices? get _services =>
      widget.services ?? AfterListeningServices.maybeRegistered;

  Future<QuizTexts> _loadTexts() =>
      (widget.quiz ?? QuizServices.registered).textsRepository.texts();

  @override
  Widget build(BuildContext context) {
    final services = _services;
    if (services == null) return const SizedBox.shrink();
    return StreamBuilder<ListeningPassage?>(
      stream: services.tracker.pending,
      initialData: services.tracker.currentPending,
      builder: (context, snapshot) {
        final passage = snapshot.data;
        if (passage == null ||
            passage.surah != widget.surah ||
            AfterListeningCard.dismissed.contains(passage.id)) {
          return const SizedBox.shrink();
        }
        return FutureBuilder<QuizTexts>(
          future: _texts ??= _loadTexts(),
          builder: (context, texts) {
            final copy = texts.data;
            if (copy == null) return const SizedBox.shrink();
            // In French, like the quiz, even in the player in Arabic.
            return Directionality(
              textDirection: TextDirection.ltr,
              child: _Card(
                passage: passage,
                texts: copy,
                onAnswer: () =>
                    Navigator.of(context, rootNavigator: true).pushNamed(
                      AfterListeningPage.routeName,
                      arguments: passage.id,
                    ),
                onLater: () => setState(
                  () => AfterListeningCard.dismissed.add(passage.id),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.passage,
    required this.texts,
    required this.onAnswer,
    required this.onLater,
  });

  final ListeningPassage passage;
  final QuizTexts texts;
  final VoidCallback onAnswer;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return QuizColumn(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Container(
        key: const ValueKey('after-listening-card'),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        texts.of(QuizTextKeys.ecouteCarteLabel, {
                          'n': passage.questionIds.length,
                        }).toUpperCase(),
                        style: QuizTextStyles.poppins(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: c.brownInk,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        texts.of(QuizTextKeys.ecouteCarteQuestion, {
                          'debut': passage.startAyah,
                          'fin': passage.endAyah,
                        }),
                        style: QuizTextStyles.poppins(
                          size: 17,
                          weight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 110),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      quran.getSurahNameArabic(passage.surah),
                      textDirection: TextDirection.rtl,
                      style: QuizTextStyles.arabic(size: 34, color: c.green),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              texts.of(QuizTextKeys.ecouteCarteInfo),
              style: QuizTextStyles.poppins(size: 13, color: c.inkSecondary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: QuizPrimaryButton(
                    key: const ValueKey('after-listening-answer'),
                    label: texts.of(QuizTextKeys.ecouteRepondre),
                    onPressed: onAnswer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('after-listening-later'),
                    onPressed: onLater,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(44, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      side: BorderSide(color: c.border, width: 2),
                    ),
                    child: Text(
                      texts.of(QuizTextKeys.ecoutePlusTard),
                      textAlign: TextAlign.center,
                      style: QuizTextStyles.poppins(
                        size: 15,
                        weight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// FunEcoute: the questions on the passage; the tafsir keeps playing.
class AfterListeningPage extends StatelessWidget {
  static const String routeName = '/quiz-apres-ecoute';

  const AfterListeningPage({
    super.key,
    required this.passageId,
    this.services,
    this.quiz,
  });

  final String passageId;
  final AfterListeningServices? services;
  final QuizServices? quiz;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? AfterListeningServices.registered;
    final quiz = this.quiz ?? QuizServices.registered;
    return QuizLoading<((QuizSession, ListeningPassage), QuizResources)>(
      load: () async =>
          (await services.startGame(passageId), await quiz.resources()),
      builder: (context, value, _) {
        final ((session, passage), resources) = value;
        return BlocProvider(
          create: (_) => QuizGameCubit(
            session,
            record: quiz.recordAnswer,
            saveHelp: quiz.saveHelp,
            clock: quiz.clock,
          ),
          child: _AfterListeningGame(
            passage: passage,
            resources: resources,
            services: services,
          ),
        );
      },
    );
  }
}

class _AfterListeningGame extends StatefulWidget {
  const _AfterListeningGame({
    required this.passage,
    required this.resources,
    required this.services,
  });

  final ListeningPassage passage;
  final QuizResources resources;
  final AfterListeningServices services;

  @override
  State<_AfterListeningGame> createState() => _AfterListeningGameState();
}

class _AfterListeningGameState extends State<_AfterListeningGame> {
  @override
  void dispose() {
    unawaited(widget.services.verses?.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final passage = widget.passage;
    final texts = widget.resources.texts;
    return BlocListener<QuizGameCubit, QuizGameState>(
      listenWhen: (previous, current) =>
          previous.phase != current.phase &&
          current.phase == QuizGamePhase.finished,
      listener: (context, state) => Navigator.of(context).pushReplacementNamed(
        AfterListeningEndPage.routeName,
        arguments: AfterListeningEndArguments(state.session, passage),
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmQuit(context, texts);
        },
        child: QuizQuestionView(
          texts: texts,
          verses: widget.resources.verses,
          chrome: QuizQuestionChrome(
            helpsEnabled: widget.resources.helpsEnabled,
            vibrations: widget.resources.vibrations,
            sounds: widget.resources.sounds,
            cardLabel: (_) => texts.of(QuizTextKeys.ecouteQuestionCarte, {
              'debut': passage.startAyah,
              'fin': passage.endAyah,
            }),
            cardArabic: (_) => quran.getSurahNameArabic(passage.surah),
            questionLead: (_, item) => RevisionCue(
              key: ValueKey('after-listening-lead-${item.questionId}'),
              item: item,
              texts: texts,
              onAnswerReady: (_) {},
            ),
            // A bar and « 1 / 2 », as in FunEcoute.
            secondHelp: (context, state, item) => _ReplayVerseHelp(
              key: ValueKey('help-replay-${item.questionId}'),
              state: state,
              item: item,
              texts: texts,
              passage: passage,
              services: widget.services,
            ),
          ),
          onClose: () => _confirmQuit(context, texts),
        ),
      ),
    );
  }

  Future<void> _confirmQuit(BuildContext context, QuizTexts texts) async {
    final session = context.read<QuizGameCubit>().state.session;
    final stop = await showQuizSheetForQuit(context, session, texts);
    if (stop == true && context.mounted) Navigator.of(context).pop();
  }
}

/// « Réécouter le verset N en wolof »: counts as a help, plays the tafsir
/// of the verse asked, then leaves the tafsir paused.
class _ReplayVerseHelp extends StatefulWidget {
  const _ReplayVerseHelp({
    super.key,
    required this.state,
    required this.item,
    required this.texts,
    required this.passage,
    required this.services,
  });

  final QuizGameState state;
  final QuizItem item;
  final QuizTexts texts;
  final ListeningPassage passage;
  final AfterListeningServices services;

  @override
  State<_ReplayVerseHelp> createState() => _ReplayVerseHelpState();
}

class _ReplayVerseHelpState extends State<_ReplayVerseHelp> {
  late final Future<bool> _available = _checkAvailable();
  bool _playing = false;

  Future<bool> _checkAvailable() async {
    final player = widget.services.verses;
    if (player == null) return false;
    final link = widget.item.link;
    return await player.file(
          link.surah,
          link.ayah,
          reciterId: widget.passage.reciterId,
        ) !=
        null;
  }

  Future<void> _play() async {
    final player = widget.services.verses;
    if (player == null) return;
    final cubit = context.read<QuizGameCubit>();
    setState(() => _playing = true);
    unawaited(cubit.showVerse());
    final link = widget.item.link;
    await player.play(
      link.surah,
      link.ayah,
      reciterId: widget.passage.reciterId,
    );
    if (mounted) setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final answering = widget.state.phase == QuizGamePhase.answering;
    return FutureBuilder<bool>(
      future: _available,
      builder: (context, snapshot) => QuizHintButton(
        key: const ValueKey('help-replay'),
        label: widget.texts.of(QuizTextKeys.ecouteReecouter, {
          'n': widget.item.link.ayah,
        }),
        onPressed: answering && snapshot.data == true && !_playing
            ? () => unawaited(_play())
            : null,
      ),
    );
  }
}

class AfterListeningEndArguments {
  const AfterListeningEndArguments(this.session, this.passage);

  final QuizSession session;
  final ListeningPassage passage;
}

/// FunEcouteFin: the verses found, and the way back to the tafsir.
class AfterListeningEndPage extends StatelessWidget {
  static const String routeName = '/quiz-apres-ecoute-fin';

  const AfterListeningEndPage({
    super.key,
    required this.arguments,
    this.services,
    this.quiz,
  });

  final AfterListeningEndArguments arguments;
  final AfterListeningServices? services;
  final QuizServices? quiz;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? AfterListeningServices.registered;
    final quiz = this.quiz ?? QuizServices.registered;
    return QuizLoading<(QuizTexts, RecitsCatalog)>(
      load: () async {
        await services.complete(arguments.passage.id);
        return (
          await quiz.textsRepository.texts(),
          await quiz.recits.catalog(),
        );
      },
      builder: (context, value, _) {
        final (texts, catalog) = value;
        return _AfterListeningEnd(
          session: arguments.session,
          passage: arguments.passage,
          texts: texts,
          linkedRecit: linkedRecit(catalog, arguments.passage),
          services: services,
        );
      },
    );
  }
}

/// A story whose questions cite a verse of the passage.
Recit? linkedRecit(RecitsCatalog catalog, ListeningPassage passage) {
  for (final question in catalog.questions) {
    final link = question.link;
    if (link.surah != passage.surah ||
        link.ayahEnd < passage.startAyah ||
        link.ayah > passage.endAyah) {
      continue;
    }
    for (final recit in catalog.recits) {
      if (recit.character == question.character) return recit;
    }
  }
  return null;
}

class _AfterListeningEnd extends StatelessWidget {
  const _AfterListeningEnd({
    required this.session,
    required this.passage,
    required this.texts,
    required this.linkedRecit,
    required this.services,
  });

  final QuizSession session;
  final ListeningPassage passage;
  final QuizTexts texts;
  final Recit? linkedRecit;
  final AfterListeningServices services;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final outcomes = session.firstOutcomes;
    final found = outcomes.where((o) => o?.isCorrect ?? false).length;
    final next = passage.nextAyah;
    final recit = linkedRecit;
    return QuizStage.result(
      child: Scaffold(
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
                      const EdgeInsets.fromLTRB(20, 28, 20, 12),
                    ),
                    children: [
                      Text(
                        texts.of(QuizTextKeys.ecouteFinTitre).toUpperCase(),
                        textAlign: TextAlign.center,
                        style: QuizTextStyles.poppins(
                          size: 13,
                          weight: FontWeight.w700,
                          color: c.goldSoft,
                        ),
                      ),
                      const SizedBox(height: 8),
                      QuizStep.still(
                        order: 0,
                        child: Text(
                          quran.getSurahNameArabic(passage.surah),
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: QuizTextStyles.arabic(
                            size: 56,
                            color: c.goldSoft,
                          ),
                        ),
                      ),
                      QuizStep(
                        order: 2,
                        child: Text(
                          texts.of(QuizTextKeys.ecouteFinScore, {
                            'n': found,
                            'total': outcomes.length,
                          }),
                          key: const ValueKey('after-listening-score'),
                          textAlign: TextAlign.center,
                          style: QuizTextStyles.poppins(
                            size: 28,
                            weight: FontWeight.w800,
                            color: c.onFill,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        texts.of(QuizTextKeys.ecouteFinTexte, {
                          'debut': passage.startAyah,
                          'fin': passage.endAyah,
                          'sourate': _surahName(passage.surah, texts),
                        }),
                        textAlign: TextAlign.center,
                        style: QuizTextStyles.poppins(
                          size: 15,
                          color: c.onGreenSoft,
                        ),
                      ),
                      if (found < outcomes.length) ...[
                        const SizedBox(height: 6),
                        Text(
                          texts.of(QuizTextKeys.ecouteFinTexteErreurs),
                          textAlign: TextAlign.center,
                          style: QuizTextStyles.poppins(
                            size: 13.5,
                            color: c.onGreenSoft,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      for (var i = 0; i < session.items.length; i++)
                        QuizStep.still(
                          order: 4 + i,
                          child: _VerseLine(
                            item: session.items[i],
                            outcome: outcomes[i],
                          ),
                        ),
                    ],
                  ),
                ),
                QuizColumn(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (next != null)
                        QuizPrimaryButton(
                          key: const ValueKey('after-listening-resume'),
                          label: texts.of(QuizTextKeys.ecouteReprendre, {
                            'n': next,
                          }),
                          icon: Icons.play_arrow_rounded,
                          tone: QuizButtonTone.gold,
                          onPressed: () async {
                            final navigator = Navigator.of(context);
                            await services.resumeTafsir(passage);
                            navigator.pop();
                          },
                        )
                      else
                        QuizPrimaryButton(
                          label: texts.of(QuizTextKeys.bilansTerminer),
                          tone: QuizButtonTone.gold,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      if (recit != null)
                        QuizTextButton(
                          key: const ValueKey('after-listening-recit'),
                          label: texts.of(QuizTextKeys.ecouteVoirRecit, {
                            'prophete': recit.character,
                          }),
                          color: c.onFill,
                          onPressed: () =>
                              Navigator.of(context).pushReplacementNamed(
                                RecitPage.routeName,
                                arguments: RecitArguments(recit.id),
                              ),
                        )
                      else if (next != null)
                        QuizTextButton(
                          label: texts.of(QuizTextKeys.bilansTerminer),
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
      ),
    );
  }
}

class _VerseLine extends StatelessWidget {
  const _VerseLine({required this.item, required this.outcome});

  final QuizItem item;
  final AnswerOutcome? outcome;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final right = outcome?.isCorrect ?? false;
    final translation = item.explanation;
    final excerpt = translation.length > 48
        ? '${translation.substring(0, 48).trimRight()}…'
        : translation;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.onFill.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            right ? Icons.check_rounded : Icons.close_rounded,
            color: right ? c.successOnDark : QuizColors.coral,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${item.link.surah}:${item.link.ayah}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: ' · « $excerpt »'),
                ],
              ),
              style: QuizTextStyles.poppins(size: 13.5, color: c.onFill),
            ),
          ),
        ],
      ),
    );
  }
}

/// The home tile: the waiting passage, else how to get one.
class AfterListeningTile extends StatelessWidget {
  const AfterListeningTile({
    super.key,
    required this.texts,
    required this.open,
    this.services,
  });

  final QuizTexts texts;
  final Future<void> Function(String route, [Object? arguments]) open;
  final AfterListeningServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? AfterListeningServices.maybeRegistered;
    return StreamBuilder<ListeningPassage?>(
      stream: services?.tracker.pending,
      initialData: services?.tracker.currentPending,
      builder: (context, snapshot) => _tile(context, snapshot.data),
    );
  }

  Widget _tile(BuildContext context, ListeningPassage? passage) {
    return QuizGameCard(
      key: const ValueKey('home-after-listening'),
      icon: Icons.hearing_rounded,
      title: texts.of(QuizTextKeys.jeuxApresEcouteTitre),
      subtitle: passage != null
          ? texts.of(QuizTextKeys.ecouteTuileAttente, {
              'debut': passage.startAyah,
              'fin': passage.endAyah,
              'sourate': _surahName(passage.surah, texts),
            })
          : texts.of(QuizTextKeys.jeuxApresEcouteSousTitre),
      onTap: () => passage != null
          ? open(AfterListeningPage.routeName, passage.id)
          : _showEmpty(context),
    );
  }

  Future<void> _showEmpty(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      final c = QuizColors.of(sheetContext);
      return Directionality(
        textDirection: TextDirection.ltr,
        child: SafeArea(
          child: QuizColumn(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  texts.of(QuizTextKeys.ecouteTuileVide),
                  key: const ValueKey('after-listening-empty'),
                  textAlign: TextAlign.center,
                  style: QuizTextStyles.poppins(size: 16, color: c.ink),
                ),
                const SizedBox(height: 16),
                QuizPrimaryButton(
                  label: texts.of(QuizTextKeys.ecouteTuileVideBouton),
                  icon: Icons.headphones_rounded,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    open(SurahAudioListPage.routeName);
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// « La vache » in French, as in the rest of the app; the transliterated
/// name in the other languages.
String _surahName(int surah, QuizTexts texts) => texts.language == 'fr'
    ? quran.getSurahNameFrench(surah)
    : quran.getSurahName(surah);
