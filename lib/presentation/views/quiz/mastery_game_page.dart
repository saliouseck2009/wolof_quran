import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_sounds.dart';
import '../../../domain/entities/quiz/mastery.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/entities/quiz/surah_sound.dart';
import '../../../domain/usecases/quiz/mastery_usecases.dart';
import '../../../domain/usecases/quiz/prayer_goal_usecases.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/mastery_widgets.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/quiz_report_button.dart';
import '../../widgets/quiz/quiz_verse_card.dart';
import '../../widgets/quiz/verse_clips.dart';
import 'collection_page.dart';
import 'manche_page.dart';
import 'mastery_page.dart';
import 'mastery_texts.dart';
import 'medal_pages.dart';
import 'prayer_goal_page.dart';
import 'quiz_home_page.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';
import 'surah_sound_gate.dart';

/// Things learned in an exercise: those with no turn left. A thing not
/// learned yet always has one, added with its last answer.
int learnedInGame(QuizSession session, int total) =>
    total -
    {
      for (final entry in session.queue.skip(session.position))
        session.items[entry.itemIndex].knowledgeKey,
    }.length;

/// The questions of the path: a step to learn, or the verses of a surah to
/// confirm or to check.
class MasteryGamePage extends StatelessWidget {
  static const String routeName = '/quiz-parcours-jeu';

  const MasteryGamePage({super.key, required this.arguments, this.services});

  final MasteryGameArguments arguments;
  final QuizServices? services;

  Future<QuizSession?> _start(MasteryServices mastery) =>
      switch (arguments.stage) {
        MasteryStage.practice => mastery.start.practice(
          arguments.step!,
          arguments.way,
        ),
        MasteryStage.confirmation => mastery.start.confirm(
          arguments.surah,
          arguments.way,
        ),
        MasteryStage.upkeep => mastery.start.check(
          arguments.surah,
          arguments.way,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    // The audio first: a game starts with something to hear.
    return arguments.way == MasteryWay.reading
        ? _page(services, null)
        : SurahSoundGate(
            surah: arguments.surah,
            services: services,
            builder: (_, sounds) => _page(services, sounds),
          );
  }

  Widget _page(QuizServices services, Map<int, VerseSound>? sounds) {
    final mastery = services.mastery!;
    return QuizLoading<_Game>(
      load: () async {
        final content = await mastery.content();
        final step = arguments.step;
        return _Game(
          session: await _start(mastery),
          resources: await services.resources(),
          name: await mastery.load.nameOf(arguments.surah),
          translation: content.catalog.translation,
          sounds: sounds,
          stage: arguments.stage,
          stepNumber: step == null
              ? 0
              : content.plan.stepsOf(step.surah).indexOf(step) + 1,
          stepVerses: step?.verses.length ?? 0,
        );
      },
      builder: (context, game, _) {
        final session = game.session;
        if (session == null) return const NothingToAsk();
        return BlocProvider(
          create: (_) => QuizGameCubit(
            session,
            record: mastery.record,
            saveHelp: services.saveHelp,
            clock: services.clock,
          ),
          child: _MasteryGame(game: game, mastery: mastery),
        );
      },
    );
  }
}

class _Game {
  final QuizSession? session;
  final QuizResources resources;
  final String name;
  final Map<String, String> translation;

  /// The files of each verse of the surah, by ear only.
  final Map<int, VerseSound>? sounds;
  final MasteryStage stage;

  /// The step learned: its number and how many verses it has.
  final int stepNumber;
  final int stepVerses;

  const _Game({
    required this.session,
    required this.resources,
    required this.name,
    required this.translation,
    required this.sounds,
    required this.stage,
    required this.stepNumber,
    required this.stepVerses,
  });

  QuizTexts get texts => resources.texts;
}

class _MasteryGame extends StatefulWidget {
  const _MasteryGame({required this.game, required this.mastery});

  final _Game game;
  final MasteryServices mastery;

  @override
  State<_MasteryGame> createState() => _MasteryGameState();
}

class _MasteryGameState extends State<_MasteryGame> {
  late final _audio = widget.mastery.audio();

  _Game get _game => widget.game;
  QuizTexts get _texts => _game.texts;
  bool get _practice => _game.stage == MasteryStage.practice;

  @override
  void dispose() {
    _audio?.stop();
    super.dispose();
  }

  String _learned(QuizSession session) => learnedText(
    _texts,
    learnedInGame(session, _game.stepVerses),
    _game.stepVerses,
  );

  @override
  Widget build(BuildContext context) {
    return BlocListener<QuizGameCubit, QuizGameState>(
      listenWhen: (previous, current) => previous.phase != current.phase,
      listener: (context, state) {
        if (state.phase == QuizGamePhase.submitting) {
          // The voice stops with the answer.
          unawaited(widget.mastery.clips.stop());
        }
        if (state.phase == QuizGamePhase.finished) {
          Navigator.of(context).pushReplacementNamed(
            MasteryEndPage.routeName,
            arguments: MasteryEndArguments(state.session),
          );
        }
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmQuit(context);
        },
        child: QuizQuestionView(
          texts: _texts,
          verses: _game.resources.verses,
          chrome: QuizQuestionChrome(
            helpsEnabled: false,
            vibrations: _game.resources.vibrations,
            sounds: _game.resources.sounds,
            cardLabel: (_) => switch (_game.stage) {
              MasteryStage.practice => _texts.of(QuizTextKeys.maitriseCarte, {
                'sourate': _game.name,
                'n': _game.stepNumber,
              }),
              MasteryStage.confirmation => _texts.of(
                QuizTextKeys.maitriseCarteConfirmation,
                {'sourate': _game.name},
              ),
              MasteryStage.upkeep => _texts.of(
                QuizTextKeys.maitriseCarteVerification,
                {'sourate': _game.name},
              ),
            },
            cardArabic: (item) => quran.getSurahNameArabic(item.link.surah),
            cardLead: _verse,
            answers: _clips,
            progress: _practice ? _progress : null,
            resultBody: _result,
          ),
          onClose: () => _confirmQuit(context),
        ),
      ),
    );
  }

  Widget _progress(BuildContext context, QuizGameState state) =>
      MasteryGameProgress(
        key: const ValueKey('mastery-progress'),
        learned: learnedInGame(state.session, _game.stepVerses),
        total: _game.stepVerses,
        text: _learned(state.session),
      );

  /// The translations in Wolof to choose from.
  Widget? _clips(BuildContext context, QuizGameState state, QuizItem item) =>
      MasteryItems.choosesSound(item)
      ? VerseClipChoices(
          key: ValueKey('clips-${state.number}'),
          id: 'choice-${state.number}',
          // They all come from the surah.
          paths: [
            for (final ref in item.context['refs']!.split(','))
              _game.sounds![int.parse(ref.split(':').last)]!.wolof,
          ],
          texts: _texts,
          clips: widget.mastery.clips,
          onChosen: state.phase == QuizGamePhase.answering
              ? context.read<QuizGameCubit>().answer
              : null,
        )
      : null;

  /// The verse asked about: in Arabic, or its translation to read or hear.
  Widget _verse(BuildContext context, QuizItem item) {
    final c = QuizColors.of(context);
    final link = item.link;
    if (!MasteryItems.choosesVerse(item)) {
      return SizedBox(
        width: double.infinity,
        child: Text(
          MasteryCatalog.arabicOf('${link.surah}:${link.ayah}'),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
          style: QuizTextStyles.arabic(size: 26, color: c.ink),
        ),
      );
    }
    if (_game.sounds case final sounds?) {
      final number = context.read<QuizGameCubit>().state.number;
      return VerseClipCue(
        key: ValueKey('cue-$number'),
        id: 'cue-$number',
        path: sounds[link.ayah]!.wolof,
        texts: _texts,
        clips: widget.mastery.clips,
      );
    }
    return Text(
      '«\u00a0${_game.translation['${link.surah}:${link.ayah}']}\u00a0»',
      style: QuizTextStyles.poppins(size: 15.5, color: c.inkBody, height: 1.5),
    );
  }

  /// What the answer changed.
  String _consequence(QuizGameState state, QuizItem item, bool right) {
    if (!right) {
      return _texts.of(
        switch (_game.stage) {
          MasteryStage.practice => QuizTextKeys.maitriseFauxExercice,
          MasteryStage.confirmation => QuizTextKeys.maitriseFauxConfirme,
          MasteryStage.upkeep => QuizTextKeys.maitriseFauxVerifie,
        },
        {'lettre': 'ABCD'[item.correctIndex]},
      );
    }
    final session = state.session;
    final comesBack = session.queue
        .skip(session.position)
        .any(
          (entry) =>
              session.items[entry.itemIndex].knowledgeKey == item.knowledgeKey,
        );
    return _texts.of(switch (_game.stage) {
      MasteryStage.practice =>
        comesBack ? QuizTextKeys.maitriseBonEncore : QuizTextKeys.maitriseBonSu,
      MasteryStage.confirmation => QuizTextKeys.maitriseBonConfirme,
      MasteryStage.upkeep => QuizTextKeys.maitriseBonVerifie,
    });
  }

  /// The verse with its translation, then the one chosen by mistake.
  Widget _result(BuildContext context, QuizGameState state, QuizItem item) {
    final c = QuizColors.of(context);
    final right = state.outcome?.isCorrect ?? false;
    final refs = item.context['refs']!.split(',');
    final chosen = state.chosenIndex;

    Widget card(int i, QuizVerseTone tone, (String, Color, Color) badge) {
      final [surah, ayah] = refs[i].split(':').map(int.parse).toList();
      return QuizVerseCard(
        key: ValueKey('verse-${refs[i]}'),
        surah: surah,
        ayah: ayah,
        // The verses of a surah of three are completed by another's.
        reference: surah == item.link.surah
            ? '${_game.name} · ${refs[i]}'
            : '${quran.getSurahName(surah)} · ${refs[i]}',
        translation: _game.translation[refs[i]],
        texts: _texts,
        audio: _audio,
        sound: _game.sounds == null
            ? null
            // A verse of another surah, beside those of one that has three:
            // its audio may not be on the phone.
            : surah != item.link.surah
            ? const SizedBox.shrink()
            : VerseClipChips(
                key: ValueKey('clips-${refs[i]}'),
                reference: refs[i],
                sound: _game.sounds![ayah]!,
                texts: _texts,
                clips: widget.mastery.clips,
              ),
        tone: tone,
        badges: [badge],
      );
    }

    return MasteryAnswer(
      key: ValueKey('result-${state.number}'),
      right: right,
      title: _texts.of(
        right
            ? QuizTextKeys.epreuveResultatBon
            : QuizTextKeys.epreuveResultatFaux,
      ),
      text: _consequence(state, item, right),
      cards: [
        card(item.correctIndex, QuizVerseTone.right, (
          _texts.of(QuizTextKeys.epreuveBonneReponse),
          c.success,
          c.onFill,
        )),
        if (!right && chosen != null)
          card(chosen, QuizVerseTone.wrong, (
            _texts.of(QuizTextKeys.epreuveTonChoix),
            c.error,
            c.onFill,
          )),
      ],
      report: QuizReportButton(
        item: item,
        contentVersion: state.session.contentVersion,
        texts: _texts,
      ),
      continueLabel: _texts.of(
        state.session.current == null
            ? QuizTextKeys.epreuveVoirResultat
            : QuizTextKeys.epreuveSuivante,
      ),
      onContinue: () {
        _audio?.stop();
        unawaited(widget.mastery.clips.stop());
        context.read<QuizGameCubit>().next();
      },
    );
  }

  Future<void> _confirmQuit(BuildContext context) async {
    final session = context.read<QuizGameCubit>().state.session;
    final stop = await showQuizSheetForQuit(
      context,
      session,
      _texts,
      progress: _practice ? _learned(session) : null,
      continueLabel: _texts.of(QuizTextKeys.maitriseFinContinuer),
    );
    if (stop == true && context.mounted) Navigator.of(context).pop();
  }
}

class _End {
  final QuizSession session;
  final MasteryStage stage;
  final MasteryOverview surah;
  final QuizTexts texts;
  final Map<String, String> translation;

  /// The number of the step just learned.
  final int stepNumber;

  /// The surah advised after this one, and its name.
  final (int, String)? following;

  /// « Comprendre ma prière », when the surah is one of its own.
  final PrayerGoal? prayer;

  /// For the medal; null when they are off.
  final QuizSounds? sounds;

  const _End({
    required this.session,
    required this.stage,
    required this.surah,
    required this.texts,
    required this.translation,
    required this.stepNumber,
    required this.following,
    required this.prayer,
    required this.sounds,
  });

  /// The medal came with the last answer of this game.
  bool get medalWon =>
      stage == MasteryStage.confirmation &&
      surah.medalAt != null &&
      !surah.medalAt!.isBefore(session.createdAt);

  int get right => session.correctAnswers;

  /// Verses missed, in the order of the surah.
  List<int> get missed => [
    for (final answer in session.answers)
      if (!answer.outcome.isCorrect) session.items[answer.itemIndex].link.ayah,
  ]..sort();
}

/// The end of a game of the path: a step learned, verses confirmed, the
/// medal, or a check.
class MasteryEndPage extends StatelessWidget {
  static const String routeName = '/quiz-parcours-fin';

  const MasteryEndPage({super.key, required this.session, this.services});

  final QuizSession session;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    final mastery = services.mastery!;
    return QuizLoading<_End>(
      load: () async {
        final number = StartMasteryUseCase.surahOf(session.ref);
        final way = MasteryWay.of(session.ref);
        final content = await mastery.content();
        final prayer = await mastery.prayer();
        return _End(
          session: session,
          stage: session.kind.masteryStage!,
          surah: await mastery.load(number, way),
          texts: await services.textsRepository.texts(),
          translation: content.catalog.translation,
          stepNumber:
              content.plan
                  .stepsOf(number)
                  .indexWhere(
                    (step) =>
                        StartMasteryUseCase.stepRef(step, way) == session.ref,
                  ) +
              1,
          following: await mastery.following(number),
          prayer: prayer != null && PrayerGoal.surahs.contains(number)
              ? prayer
              : null,
          sounds: await services.activeSounds(),
        );
      },
      builder: (context, end, _) =>
          end.medalWon ? _MedalWon(end: end) : _Report(end: end),
    );
  }
}

/// The path of the surah advised next, over the pages that led here.
void _openFollowing(BuildContext context, int surah) =>
    Navigator.of(context).pushNamedAndRemoveUntil(
      MasteryPage.routeName,
      (route) =>
          route.isFirst ||
          route.settings.name == CollectionPage.routeName ||
          route.settings.name == PrayerGoalPage.routeName ||
          route.settings.name == QuizHomePage.routeName,
      arguments: SurahCardArguments(surah),
    );

class _MedalWon extends StatelessWidget {
  const _MedalWon({required this.end});

  final _End end;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final _End(:texts, :surah, :following, :prayer) = end;
    final prayerDone = prayer != null && prayer.isComplete;
    return QuizStage.medal(
      sounds: end.sounds,
      child: Scaffold(
        backgroundColor: c.background,
        body: MedalRays(
          opens: true,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: c.ink),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: QuizLayout.padding(
                      context,
                      const EdgeInsets.symmetric(horizontal: 24),
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 30),
                        MedalCoin(
                          arabic: quran.getSurahNameArabic(surah.surah),
                          number: surah.surah,
                          spins: true,
                        ),
                        const SizedBox(height: 24),
                        QuizStep(
                          order: 0,
                          child: Text(
                            texts.of(QuizTextKeys.bilansMedailleNouvelle),
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 12.5,
                              weight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: c.onGold,
                            ),
                          ),
                        ),
                        QuizStep.pop(
                          order: 1,
                          child: Text(
                            surah.name,
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 30,
                              weight: FontWeight.w800,
                              color: c.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        QuizStep(
                          order: 2,
                          child: Text(
                            texts.of(
                              prayerDone
                                  ? QuizTextKeys.maPriereFinComplet
                                  : surah.way == MasteryWay.listening
                                  ? QuizTextKeys.oreilleFinMedailleTexte
                                  : QuizTextKeys.maitriseFinMedailleTexte,
                            ),
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 15,
                              height: 1.5,
                              color: c.inkBody,
                            ),
                          ),
                        ),
                        if (prayer != null) ...[
                          const SizedBox(height: 18),
                          QuizStep(
                            order: 3,
                            child: Text(
                              texts.of(QuizTextKeys.maPriereFinCompte, {
                                'n': prayer.earned,
                                'total': prayer.total,
                              }),
                              key: const ValueKey('medal-prayer'),
                              textAlign: TextAlign.center,
                              style: QuizTextStyles.poppins(
                                size: 14,
                                weight: FontWeight.w700,
                                color: c.green,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                QuizColumn(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      QuizPrimaryButton(
                        key: const ValueKey('medal-share'),
                        label: texts.of(QuizTextKeys.partagePartagerMaMedaille),
                        icon: Icons.ios_share_rounded,
                        tone: QuizButtonTone.gold,
                        onPressed: () => Navigator.of(context).pushNamed(
                          MedalSharePage.routeName,
                          arguments: MedalArguments.surah(surah.surah),
                        ),
                      ),
                      if (prayerDone) ...[
                        const SizedBox(height: 12),
                        QuizPrimaryButton(
                          key: const ValueKey('medal-see-prayer'),
                          label: texts.of(QuizTextKeys.maPriereBoutonVoir),
                          onPressed: () =>
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                PrayerGoalPage.routeName,
                                (route) =>
                                    route.isFirst ||
                                    route.settings.name ==
                                        QuizHomePage.routeName,
                              ),
                        ),
                      ] else if (following case (final number, final name)) ...[
                        const SizedBox(height: 12),
                        QuizPrimaryButton(
                          key: const ValueKey('mastery-following'),
                          label: texts.of(QuizTextKeys.maitriseBoutonSuivante, {
                            'sourate': name,
                          }),
                          onPressed: () => _openFollowing(context, number),
                        ),
                      ],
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

class _Report extends StatelessWidget {
  const _Report({required this.end});

  final _End end;

  @override
  Widget build(BuildContext context) {
    final _End(:texts, :surah, :stage, :missed) = end;
    final next = masteryNextRoute(surah);
    final left = surah.total - surah.confirmed;
    final (String title, String text) = switch (stage) {
      MasteryStage.practice => (
        texts.of(QuizTextKeys.maitriseFinEtapeTitre, {'n': end.stepNumber}),
        texts.of(QuizTextKeys.maitriseFinEtapeTexte),
      ),
      MasteryStage.confirmation => (
        justConfirmedText(texts, end.right),
        leftToConfirmText(texts, left, medal: surah.medalAt != null),
      ),
      MasteryStage.upkeep => (
        texts.of(
          missed.isEmpty
              ? QuizTextKeys.maitriseFinVerifiesTitre
              : QuizTextKeys.maitriseRafraichir,
        ),
        checkedText(texts, end.right, end.session.answers.length),
      ),
    };
    // A check only leads to another when more verses wait.
    final goesOn =
        next != null &&
        (stage != MasteryStage.upkeep || surah.next == MasteryNextKind.check);
    return MasteryReport(
      success: missed.isEmpty,
      title: title,
      text: text,
      details: [
        if (stage != MasteryStage.upkeep)
          MasteryReportBar(
            learned: surah.learned / surah.total,
            confirmed: surah.confirmed / surah.total,
            text: stage == MasteryStage.practice
                ? learnedText(texts, surah.learned, surah.total)
                : confirmedText(texts, surah.confirmed, surah.total),
          ),
        // An exercise ends with everything learned.
        if (stage != MasteryStage.practice && missed.isNotEmpty) ...[
          MasteryReportTitle(
            texts.of(
              stage == MasteryStage.confirmation
                  ? QuizTextKeys.maitriseFinReapprendre
                  : QuizTextKeys.maitriseFinDemain,
            ),
          ),
          for (final ayah in missed)
            _MissedVerse(
              label: texts.of(QuizTextKeys.epreuveVersetCourt, {'n': ayah}),
              text: end.translation['${surah.surah}:$ayah']!,
            ),
        ],
      ],
      goOn: goesOn
          ? (
              texts.of(switch (surah.next) {
                MasteryNextKind.discover || MasteryNextKind.practise
                    when stage == MasteryStage.practice =>
                  QuizTextKeys.maitriseFinEtapeSuivante,
                MasteryNextKind.practise
                    when surah.openStep!.step.verses.any(missed.contains) =>
                  QuizTextKeys.maitriseFinReapprendreBouton,
                _ => QuizTextKeys.maitriseFinContinuer,
              }),
              () => Navigator.of(
                context,
              ).pushReplacementNamed(next.$1, arguments: next.$2),
            )
          : null,
      backLabel: texts.of(QuizTextKeys.maitriseFinRetour),
    );
  }
}

class _MissedVerse extends StatelessWidget {
  const _MissedVerse({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: c.errorBackground,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: QuizTextStyles.poppins(
                size: 13,
                weight: FontWeight.w700,
                color: c.onError,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '«\u00a0$text\u00a0»',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: QuizTextStyles.poppins(size: 13.5, color: c.inkBody),
            ),
          ),
        ],
      ),
    );
  }
}
