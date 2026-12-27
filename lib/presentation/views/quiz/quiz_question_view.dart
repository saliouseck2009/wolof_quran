import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_haptics.dart';
import '../../../core/quiz/quiz_motion.dart';
import '../../../core/quiz/quiz_sounds.dart';
import '../../../core/quiz/verse_text_service.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/usecases/quiz/mastery_usecases.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/quiz_answer_button.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_effects.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_pill.dart';
import '../../widgets/quiz/quiz_stepper.dart';
import '../../widgets/quiz/quiz_report_button.dart';
import '../../widgets/quiz/quiz_result_panel.dart';
import '../../widgets/quiz/quiz_sheet.dart';
import '../../widgets/quiz/quiz_story_card.dart';
import '../../widgets/quiz/quiz_swap.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/tafsir_verse_chip.dart';

/// What a game shows around the shared question engine.
class QuizQuestionChrome {
  /// « RÉCIT DE MUSA · 2/4 », « RÉVISION ».
  final String Function(QuizGameState state) cardLabel;

  /// موسى, مراجعة.
  final String Function(QuizItem item) cardArabic;

  final QuizCardTone tone;

  /// Replaces the bar with the close button and the progress (the
  /// question of the day has a header of its own).
  final Widget Function(BuildContext context, QuizGameState state)? header;

  /// Replaces the dots between the close button and the streak (the verses
  /// learned of a step, whose turns grow with each mistake).
  final Widget Function(BuildContext context, QuizGameState state)? progress;

  /// A verse or playback cue before the prompt, used by mixed revisions.
  final Widget? Function(BuildContext context, QuizItem item)? questionLead;

  /// The cue can hold answers until an excerpt is heard or reading chosen.
  final ValueListenable<bool>? answerEnabled;

  /// Replaces the result panel (the question of the day has its own
  /// actions after the answer).
  final Widget Function(
    BuildContext context,
    QuizGameState state,
    QuizItem item,
  )?
  resultPanel;

  /// The helps of the game, unless switched off in the quiz settings.
  final bool helpsEnabled;

  /// A haptic tap on each answer (« Vibrations » of the quiz settings).
  final bool vibrations;

  /// A short sound on each answer (« Sons »), null when they are off.
  final QuizSounds? sounds;

  /// Replaces « Voir le verset » (« Réécouter le verset N en wolof »).
  final Widget Function(
    BuildContext context,
    QuizGameState state,
    QuizItem item,
  )?
  secondHelp;

  /// Above the question, inside its card (the verse of a surah test).
  final Widget? Function(BuildContext context, QuizItem item)? cardLead;

  /// Replaces the answers and the result panel once answered (the verses
  /// to discover of a surah test).
  final Widget Function(
    BuildContext context,
    QuizGameState state,
    QuizItem item,
  )?
  resultBody;

  /// The verses of the question, in the result panel.
  final Widget Function(BuildContext context, QuizItem item)? resultVerse;

  /// A second action of the result panel (« Rejouer » an excerpt).
  final (String label, VoidCallback onPressed)? resultAction;

  /// Replaces the verse reference of the result panel.
  final String Function(QuizItem item)? reference;

  /// Replaces the choices (a number to type).
  final Widget? Function(
    BuildContext context,
    QuizGameState state,
    QuizItem item,
  )?
  answers;

  /// Shown under the answers while the question waits.
  final Widget? Function(BuildContext context, QuizItem item)? footer;

  /// The question stays in its card, under its lead, with the result (a right answer of the
  /// challenge, on screen for a second).
  final bool Function(QuizGameState state)? keepsCard;

  /// The surah a choice names, to show its Arabic name.
  final int? Function(QuizItem item, int choice)? choiceSurah;

  const QuizQuestionChrome({
    required this.cardLabel,
    required this.cardArabic,
    this.tone = QuizCardTone.story,
    this.header,
    this.progress,
    this.questionLead,
    this.answerEnabled,
    this.resultPanel,
    this.helpsEnabled = true,
    this.vibrations = true,
    this.sounds,
    this.secondHelp,
    this.answers,
    this.footer,
    this.reference,
    this.cardLead,
    this.resultBody,
    this.resultVerse,
    this.resultAction,
    this.keepsCard,
    this.choiceSurah,
  });
}

/// A light tap for a right answer, a stronger one for a mistake. Nothing
/// while a verse is read: only answers vibrate.
void quizAnswerHaptic(AnswerOutcome? outcome) {
  if (outcome == null) return;
  if (outcome.isCorrect) {
    QuizHaptics.light();
  } else {
    QuizHaptics.strong();
  }
}

/// FunQuestion, FunQVerset, FunBravo and FunOups for any game.
///
/// After a touch: a short suspense, the answers take their colours, the
/// result comes up; then the question leaves and the next one comes. A
/// touch skips what is left of it. A verse never moves, it fades.
class QuizQuestionView extends StatefulWidget {
  final QuizTexts texts;
  final VerseTextService verses;
  final QuizQuestionChrome chrome;

  /// The close button: the game decides (FunQuitManche for a round).
  final VoidCallback onClose;

  const QuizQuestionView({
    super.key,
    required this.texts,
    required this.verses,
    required this.chrome,
    required this.onClose,
  });

  @override
  State<QuizQuestionView> createState() => _QuizQuestionViewState();
}

/// Notifies that the player touched the screen.
class _Touch extends ChangeNotifier {
  void notify() => notifyListeners();
}

class _QuizQuestionViewState extends State<QuizQuestionView>
    with SingleTickerProviderStateMixin {
  static const _letters = ['A', 'B', 'C', 'D'];

  /// The suspense, then the time of the colours when the result takes the
  /// place of the answers.
  late final AnimationController _wait = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  final _Touch _touch = _Touch();
  final ScrollController _scroll = ScrollController();

  /// The answers show their colours before the result replaces them.
  bool _revealing = false;

  QuizTexts get texts => widget.texts;
  VerseTextService get verses => widget.verses;
  QuizQuestionChrome get chrome => widget.chrome;

  @override
  void dispose() {
    _wait.dispose();
    _touch.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Ends after [duration], at a touch, or with the page.
  Future<void> _waitFor(Duration duration) async {
    _wait.duration = duration;
    try {
      await _wait.forward(from: 0).orCancel;
    } on TickerCanceled {
      // Skipped.
    }
  }

  void _skip() {
    if (_wait.isAnimating) _wait.stop();
    _touch.notify();
  }

  void _answer(int choice) => context.read<QuizGameCubit>().answer(
    choice,
    suspense: QuizMotion.reduced(context)
        ? null
        : _waitFor(
            chrome.resultBody == null
                ? QuizMotion.suspense
                : QuizMotion.shortSuspense,
          ),
  );

  Future<void> _onPhase(QuizGameState state) async {
    if (state.phase == QuizGamePhase.answering) {
      // The next question starts from its top.
      if (_scroll.hasClients) _scroll.jumpTo(0);
      return;
    }
    if (state.phase != QuizGamePhase.result) return;
    if (chrome.vibrations) quizAnswerHaptic(state.outcome);
    if (state.outcome case final outcome?) {
      unawaited(
        chrome.sounds?.play(
          outcome.isCorrect ? QuizSound.right : QuizSound.wrong,
        ),
      );
    }
    final item = state.item;
    if (item == null ||
        chrome.resultBody == null ||
        chrome.answers?.call(context, state, item) != null ||
        QuizMotion.reduced(context)) {
      return;
    }
    _revealing = true;
    await _waitFor(QuizMotion.reveal);
    if (mounted) setState(() => _revealing = false);
  }

  /// A verse is on screen with this question: nothing slides.
  static bool _showsQuran(QuizItem item) => const {
    'maitrise',
    'epreuve',
    'memorisation',
    'devine',
  }.contains(item.game);

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return BlocListener<QuizGameCubit, QuizGameState>(
      listenWhen: (previous, current) => previous.phase != current.phase,
      listener: (_, state) => _onPhase(state),
      child: BlocBuilder<QuizGameCubit, QuizGameState>(
        // The last result stays on screen while the end of the game opens
        // over it: not its question again.
        buildWhen: (_, current) => current.phase != QuizGamePhase.finished,
        builder: (context, state) {
          final item = state.item;
          if (item == null) return Scaffold(backgroundColor: c.background);
          final showingResult =
              state.phase == QuizGamePhase.result && !_revealing;
          return Scaffold(
            backgroundColor: c.background,
            body: Listener(
              onPointerDown: (_) => _skip(),
              child: SafeArea(
                // A header of its own paints under the status bar.
                top: chrome.header == null,
                bottom: !showingResult,
                // The header and the result panel paint up to the edges: each
                // block keeps its own content clear of the notch.
                left: false,
                right: false,
                child: Column(
                  children: [
                    chrome.header?.call(context, state) ??
                        _TopBar(
                          state: state,
                          chrome: chrome,
                          texts: texts,
                          onClose: widget.onClose,
                        ),
                    Expanded(
                      child: QuizSwap(
                        id: state.number,
                        slides: !_showsQuran(item),
                        duration: QuizMotion.turn,
                        skip: _touch,
                        child: _turn(
                          context,
                          state,
                          item,
                          showingResult: showingResult,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// All that changes with the question: itself, its answers, its result.
  Widget _turn(
    BuildContext context,
    QuizGameState state,
    QuizItem item, {
    required bool showingResult,
  }) {
    final replaced = showingResult && chrome.resultBody != null;
    return Column(
      children: [
        Expanded(
          child: QuizSwap(
            id: replaced,
            // The other way round, it is the next question.
            animated: replaced,
            duration: QuizMotion.fade,
            skip: _touch,
            child: SafeArea(
              top: false,
              bottom: false,
              child: replaced
                  ? chrome.resultBody!(context, state, item)
                  : _questionBody(
                      context,
                      state,
                      item,
                      showingResult: showingResult,
                    ),
            ),
          ),
        ),
        if (showingResult && chrome.resultBody == null)
          QuizRise(
            skip: _touch,
            child:
                chrome.resultPanel?.call(context, state, item) ??
                _resultPanel(context, state, item),
          ),
      ],
    );
  }

  /// The question above its answers, or next to them on a phone held
  /// sideways.
  Widget _questionBody(
    BuildContext context,
    QuizGameState state,
    QuizItem item, {
    required bool showingResult,
  }) {
    final c = QuizColors.of(context);
    final folded = showingResult && !(chrome.keepsCard?.call(state) ?? false);
    final question = QuizEntrance(
      order: 0,
      child: _FoldingQuestion(
        key: ValueKey('question-${state.number}'),
        folded: folded,
        skip: _touch,
        child: folded
            ? Text(
                frenchSpaces(item.question),
                style: QuizTextStyles.poppins(
                  size: 19,
                  weight: FontWeight.w700,
                  color: c.ink.withValues(alpha: 0.55),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (chrome.questionLead?.call(context, item)
                      case final lead?) ...[
                    lead,
                    const SizedBox(height: 16),
                  ],
                  _QuestionCard(
                    state: state,
                    item: item,
                    chrome: chrome,
                    texts: texts,
                  ),
                ],
              ),
      ),
    );
    final custom = chrome.answers?.call(context, state, item);
    final answers = [
      if (custom != null) QuizEntrance(order: 1, child: custom),
      for (var i = 0; custom == null && i < item.choices.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        QuizEntrance(
          order: i + 1,
          child: chrome.answerEnabled == null
              ? _answerButton(context, state, item, i, enabled: true)
              : ValueListenableBuilder<bool>(
                  valueListenable: chrome.answerEnabled!,
                  builder: (context, enabled, _) =>
                      _answerButton(context, state, item, i, enabled: enabled),
                ),
        ),
      ],
      if (!showingResult && chrome.footer != null) ...[
        const SizedBox(height: 18),
        QuizEntrance(
          order: item.choices.length + 1,
          child: chrome.footer!(context, item) ?? const SizedBox.shrink(),
        ),
      ],
      if (state.error != null) ...[
        const SizedBox(height: 12),
        Text(
          state.error!,
          style: QuizTextStyles.poppins(size: 12, color: c.danger),
        ),
      ],
    ];
    // The helps sit at the bottom when there is room and scroll with the
    // answers when the text is large.
    final content = Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuizColumn(
          maxWidth: QuizLayout.question(context),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: QuizLayout.isSideways(context)
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 20,
                  children: [
                    Expanded(child: question),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: answers,
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [question, const SizedBox(height: 18), ...answers],
                ),
        ),
        if (!showingResult &&
            state.session.params.helpsAllowed &&
            chrome.helpsEnabled)
          QuizEntrance(
            order: item.choices.length + 1,
            child: _HelpBar(
              state: state,
              item: item,
              texts: texts,
              verses: verses,
              secondHelp: chrome.secondHelp?.call(context, state, item),
            ),
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        controller: _scroll,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: content,
        ),
      ),
    );
  }

  Widget _answerButton(
    BuildContext context,
    QuizGameState state,
    QuizItem item,
    int i, {
    required bool enabled,
  }) {
    // « De quelle sourate vient ce verset ? »: its number, its Arabic name.
    final surah =
        item.game == 'memorisation' && item.context['format'] == 'sourate'
        ? int.tryParse((item.context['memo_refs'] ?? '').split(',')[i])
        : null;
    final named = surah ?? chrome.choiceSurah?.call(item, i);
    final verse =
        item.game == 'epreuve' ||
        item.game == 'maitrise' ||
        (item.game == 'memorisation' && item.context['format'] == 'suite');
    return QuizAnswerButton(
      key: ValueKey('answer-$i'),
      subtitle: surah == null
          ? null
          : texts.of(QuizTextKeys.memorisationSourateNumero, {'n': surah}),
      arabicName: named == null ? null : quran.getSurahNameArabic(named),
      letter: _letters[i],
      text: item.choices[i].text,
      // « Quel est ce verset en arabe ? »
      arabic:
          verse &&
          (item.game == 'maitrise'
              ? MasteryItems.choosesVerse(item)
              : item.context['format'] != 'A'),
      quran: verse,
      compact: item.choices.any((choice) => choice.text.length > 100),
      state: _answerState(state, item, i),
      onTap:
          enabled &&
              state.phase == QuizGamePhase.answering &&
              state.help.removedChoice != i
          ? () => _answer(i)
          : null,
    );
  }

  static QuizAnswerState _answerState(
    QuizGameState state,
    QuizItem item,
    int i,
  ) {
    switch (state.phase) {
      case QuizGamePhase.answering:
        return state.help.removedChoice == i
            ? QuizAnswerState.removed
            : QuizAnswerState.normal;
      case QuizGamePhase.submitting:
        return state.chosenIndex == i
            ? QuizAnswerState.selected
            : state.help.removedChoice == i
            ? QuizAnswerState.removed
            : QuizAnswerState.normal;
      case QuizGamePhase.result:
      case QuizGamePhase.finished:
        if (item.choices[i].correct) return QuizAnswerState.correct;
        if (state.chosenIndex == i) return QuizAnswerState.wrong;
        return QuizAnswerState.removed;
    }
  }

  Widget _resultPanel(
    BuildContext context,
    QuizGameState state,
    QuizItem item,
  ) {
    final outcome = state.outcome ?? AnswerOutcome.wrong;
    final streak = state.session.streak;
    final link = item.link;
    final reference =
        chrome.reference?.call(item) ??
        verses.reference(link.surah, link.ayah, link.ayahEnd);
    final String subtitle;
    if (outcome.isCorrect) {
      final found = texts.of(
        outcome == AnswerOutcome.alone
            ? QuizTextKeys.questionTrouveSeul
            : QuizTextKeys.questionTrouveAvecIndice,
      );
      subtitle = streak >= 2
          ? '$found · ${texts.of(QuizTextKeys.questionDAffilee, {'n': streak})}'
          : found;
    } else {
      subtitle = texts.of(QuizTextKeys.questionBonneReponseEtait, {
        'reponse': item.correctChoice.text,
      });
    }
    return QuizResultPanel(
      key: const ValueKey('result-panel'),
      success: outcome.isCorrect,
      title: texts.of(
        outcome.isCorrect
            ? QuizTextKeys.questionBravo
            : QuizTextKeys.questionPresque,
      ),
      subtitle: subtitle,
      verse: chrome.resultVerse?.call(context, item),
      explanation: item.explanation,
      reference: reference,
      tafsir: TafsirVerseChip(
        key: ValueKey('tafsir-${link.surah}-${link.ayah}'),
        surah: link.surah,
        ayah: link.ayah,
        label: texts.of(QuizTextKeys.questionEcouterTafsir),
      ),
      note: !outcome.isCorrect && state.session.params.sendsToRevision
          ? texts.of(QuizTextKeys.questionRevientRevision)
          : null,
      secondaryLabel: chrome.resultAction?.$1,
      onSecondary: chrome.resultAction?.$2,
      report: QuizReportButton(
        item: item,
        contentVersion: state.session.contentVersion,
        texts: texts,
      ),
      continueLabel: texts.of(QuizTextKeys.questionContinuer),
      onContinue: () => context.read<QuizGameCubit>().next(),
    );
  }
}

class _TopBar extends StatelessWidget {
  final QuizGameState state;
  final QuizQuestionChrome chrome;
  final QuizTexts texts;
  final VoidCallback onClose;

  const _TopBar({
    required this.state,
    required this.chrome,
    required this.texts,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final session = state.session;
    final streak = session.streak;
    final pill = streak >= 2
        ? Padding(
            padding: const EdgeInsets.only(left: 10),
            child: QuizStreakPill(streak: streak),
          )
        : const SizedBox.shrink();
    return QuizColumn(
      maxWidth: QuizLayout.question(context),
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('quiz-close'),
            onPressed: onClose,
            icon: Icon(Icons.close_rounded, color: c.inkSecondary),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
          const SizedBox(width: 4),
          Expanded(
            // One dot per turn: a revision grows with its retries.
            child:
                chrome.progress?.call(context, state) ??
                QuizStepper(
                  outcomes: session.turnOutcomes,
                  current: state.number,
                ),
          ),
          if (QuizMotion.reduced(context))
            pill
          else
            AnimatedSize(
              duration: QuizMotion.rise,
              curve: QuizMotion.enter,
              child: pill,
            ),
        ],
      ),
    );
  }
}

/// The card of a question folds into its text, once answered: the answers
/// follow it up.
class _FoldingQuestion extends StatelessWidget {
  final bool folded;
  final Listenable skip;
  final Widget child;

  const _FoldingQuestion({
    super.key,
    required this.folded,
    required this.skip,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final question = QuizSwap(
      id: folded,
      duration: QuizMotion.rise,
      skip: skip,
      child: child,
    );
    if (QuizMotion.reduced(context)) return question;
    return AnimatedSize(
      duration: QuizMotion.rise,
      curve: QuizMotion.enter,
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      child: question,
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final QuizGameState state;
  final QuizItem item;
  final QuizQuestionChrome chrome;
  final QuizTexts texts;

  const _QuestionCard({
    required this.state,
    required this.item,
    required this.chrome,
    required this.texts,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return QuizStoryCard(
      label: chrome.cardLabel(state),
      arabic: chrome.cardArabic(item),
      tone: chrome.tone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.reformulated) ...[
            QuizPill(
              key: const ValueKey('reformulated'),
              text: texts
                  .of(QuizTextKeys.questionFormuleeAutrement)
                  .toUpperCase(),
              background: c.goldPill,
              foreground: c.onGold,
              icon: Icons.replay_rounded,
              fontSize: 11,
            ),
            const SizedBox(height: 10),
          ],
          if (chrome.cardLead?.call(context, item) case final lead?) ...[
            lead,
            const SizedBox(height: 14),
          ],
          Text(
            frenchSpaces(item.question),
            style: QuizTextStyles.poppins(
              size: 21,
              weight: FontWeight.w700,
              color: c.ink,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpBar extends StatelessWidget {
  final QuizGameState state;
  final QuizItem item;
  final QuizTexts texts;
  final VerseTextService verses;

  final Widget? secondHelp;

  const _HelpBar({
    required this.state,
    required this.item,
    required this.texts,
    required this.verses,
    this.secondHelp,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final cubit = context.read<QuizGameCubit>();
    final answering = state.phase == QuizGamePhase.answering;
    final hint = item.hint;
    return Padding(
      padding: QuizLayout.padding(
        context,
        const EdgeInsets.fromLTRB(20, 4, 20, 16),
        maxWidth: QuizLayout.question(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                color: c.goldStroke,
                size: 22,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  texts.of(QuizTextKeys.questionCoupDePouce),
                  style: QuizTextStyles.poppins(
                    size: 14,
                    weight: FontWeight.w700,
                    color: c.onHint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: QuizHintButton(
                  key: const ValueKey('help-remove'),
                  label: texts.of(QuizTextKeys.questionRetirerReponse),
                  onPressed: answering && state.help.removedChoice == null
                      ? cubit.removeAnswer
                      : null,
                ),
              ),
              if (secondHelp != null) ...[
                const SizedBox(width: 12),
                Expanded(child: secondHelp!),
              ] else
              // Hidden when the question has no hint verse.
              if (hint != null) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: QuizHintButton(
                    key: const ValueKey('help-verse'),
                    label: texts.of(QuizTextKeys.questionVoirVerset),
                    onPressed: answering
                        ? () {
                            cubit.showVerse();
                            showQuizSheet<void>(
                              context: context,
                              builder: (_) => QuizVerseSheet(
                                surah: hint.surah,
                                ayah: hint.ayah,
                                texts: texts,
                                verses: verses,
                              ),
                            );
                          }
                        : null,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// FunQVerset: the hint verse in Arabic and its translation.
class QuizVerseSheet extends StatelessWidget {
  final int surah;
  final int ayah;
  final QuizTexts texts;
  final VerseTextService verses;

  const QuizVerseSheet({
    super.key,
    required this.surah,
    required this.ayah,
    required this.texts,
    required this.verses,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final translation = verses.translation(surah, ayah);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                texts.of(QuizTextKeys.questionVersetPanneauTitre),
                style: QuizTextStyles.poppins(
                  size: 18,
                  weight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
            ),
            QuizPill(
              text: verses.reference(surah, ayah),
              background: c.greenLight,
              foreground: c.greenInk,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                verses.arabic(surah, ayah),
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: QuizTextStyles.arabic(size: 24, color: c.ink),
              ),
              if (translation != null) ...[
                Divider(color: c.warmBorder, height: 24),
                Text(
                  translation,
                  style: QuizTextStyles.poppins(
                    size: 14.5,
                    color: c.ink,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        TafsirVerseChip(
          surah: surah,
          ayah: ayah,
          label: texts.of(QuizTextKeys.questionEcouterTafsir),
        ),
        Text(
          texts.of(QuizTextKeys.questionAvecIndiceInfo),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(size: 12.5, color: c.inkSecondary),
        ),
        const SizedBox(height: 14),
        QuizPrimaryButton(
          label: texts.of(QuizTextKeys.questionRevenirQuestion),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
