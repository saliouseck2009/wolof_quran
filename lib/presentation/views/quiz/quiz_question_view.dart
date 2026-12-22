import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/verse_text_service.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/quiz_answer_button.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_pill.dart';
import '../../widgets/quiz/quiz_progress_segments.dart';
import '../../widgets/quiz/quiz_result_panel.dart';
import '../../widgets/quiz/quiz_sheet.dart';
import '../../widgets/quiz/quiz_story_card.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/tafsir_verse_chip.dart';

/// What a game shows around the shared question engine.
class QuizQuestionChrome {
  /// « RÉCIT DE MUSA · 2/4 », « RÉVISION ».
  final String Function(QuizGameState state) cardLabel;

  /// موسى, مراجعة.
  final String Function(QuizItem item) cardArabic;

  final QuizCardTone tone;

  /// One segment per question (a round), or a bar with « 1 / N » (a
  /// revision, whose length can grow with retries).
  final bool segmented;

  /// Replaces the bar with the close button and the progress (the
  /// question of the day has a header of its own).
  final Widget Function(BuildContext context, QuizGameState state)? header;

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

  /// Replaces « Voir le verset » (« Réécouter le verset N en wolof »).
  final Widget Function(
    BuildContext context,
    QuizGameState state,
    QuizItem item,
  )?
  secondHelp;

  /// Runs after « Continuer », before the next question (a surah just
  /// completed).
  final Future<void> Function(BuildContext context, QuizGameState state)?
  beforeNext;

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
    this.segmented = true,
    this.header,
    this.questionLead,
    this.answerEnabled,
    this.resultPanel,
    this.helpsEnabled = true,
    this.vibrations = true,
    this.secondHelp,
    this.beforeNext,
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
    HapticFeedback.lightImpact();
  } else {
    HapticFeedback.heavyImpact();
  }
}

/// FunQuestion, FunQVerset, FunBravo and FunOups for any game.
class QuizQuestionView extends StatelessWidget {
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

  static const _letters = ['A', 'B', 'C', 'D'];

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return BlocListener<QuizGameCubit, QuizGameState>(
      listenWhen: (previous, current) =>
          chrome.vibrations &&
          previous.phase != current.phase &&
          current.phase == QuizGamePhase.result,
      listener: (_, state) => quizAnswerHaptic(state.outcome),
      child: BlocBuilder<QuizGameCubit, QuizGameState>(
        builder: (context, state) {
          final item = state.item;
          if (item == null) return Scaffold(backgroundColor: c.background);
          final showingResult = state.phase == QuizGamePhase.result;
          final keepsCard =
              showingResult && (chrome.keepsCard?.call(state) ?? false);
          final lead = showingResult && !keepsCard
              ? null
              : chrome.questionLead?.call(context, item);
          return Scaffold(
            backgroundColor: c.background,
            body: SafeArea(
              // A header of its own paints under the status bar.
              top: chrome.header == null,
              bottom: !showingResult,
              child: Column(
                children: [
                  chrome.header?.call(context, state) ??
                      _TopBar(
                        state: state,
                        chrome: chrome,
                        texts: texts,
                        onClose: onClose,
                      ),
                  if (showingResult && chrome.resultBody != null)
                    Expanded(child: chrome.resultBody!(context, state, item))
                  else
                    // The helps sit at the bottom when there is room and
                    // scroll with the answers when the text is large.
                    Expanded(
                      child: CustomScrollView(
                        slivers: [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    8,
                                    20,
                                    20,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (lead != null) ...[
                                        lead,
                                        const SizedBox(height: 16),
                                      ],
                                      if (showingResult && !keepsCard)
                                        Text(
                                          item.question,
                                          style: QuizTextStyles.poppins(
                                            size: 19,
                                            weight: FontWeight.w700,
                                            color: c.ink.withValues(
                                              alpha: 0.55,
                                            ),
                                          ),
                                        )
                                      else
                                        _QuestionCard(
                                          state: state,
                                          item: item,
                                          chrome: chrome,
                                          texts: texts,
                                        ),
                                      const SizedBox(height: 18),
                                      for (
                                        var i = 0;
                                        i < item.choices.length;
                                        i++
                                      ) ...[
                                        if (i > 0) const SizedBox(height: 12),
                                        if (chrome.answerEnabled == null)
                                          _answerButton(
                                            context,
                                            state,
                                            item,
                                            i,
                                            enabled: true,
                                          )
                                        else
                                          ValueListenableBuilder<bool>(
                                            valueListenable:
                                                chrome.answerEnabled!,
                                            builder: (context, enabled, _) =>
                                                _answerButton(
                                                  context,
                                                  state,
                                                  item,
                                                  i,
                                                  enabled: enabled,
                                                ),
                                          ),
                                      ],
                                      if (!showingResult &&
                                          chrome.footer != null) ...[
                                        const SizedBox(height: 18),
                                        chrome.footer!(context, item) ??
                                            const SizedBox.shrink(),
                                      ],
                                      if (state.error != null) ...[
                                        const SizedBox(height: 12),
                                        Text(
                                          state.error!,
                                          style: QuizTextStyles.poppins(
                                            size: 12,
                                            color: c.error,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (!showingResult &&
                                    state.session.params.helpsAllowed &&
                                    chrome.helpsEnabled) ...[
                                  const Spacer(),
                                  _HelpBar(
                                    state: state,
                                    item: item,
                                    texts: texts,
                                    verses: verses,
                                    secondHelp: chrome.secondHelp?.call(
                                      context,
                                      state,
                                      item,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (showingResult && chrome.resultBody == null)
                    chrome.resultPanel?.call(context, state, item) ??
                        _resultPanel(context, state, item),
                ],
              ),
            ),
          );
        },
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
    return QuizAnswerButton(
      key: ValueKey('answer-$i'),
      subtitle: surah == null
          ? null
          : texts.of(QuizTextKeys.memorisationSourateNumero, {'n': surah}),
      arabicName: named == null ? null : quran.getSurahNameArabic(named),
      letter: _letters[i],
      text: item.choices[i].text,
      // Format B of the surah tests: « Quel est ce verset en arabe ? »
      arabic:
          (item.game == 'epreuve' && item.context['format'] == 'B') ||
          (item.game == 'memorisation' && item.context['format'] == 'suite'),
      compact: item.choices.any((choice) => choice.text.length > 100),
      state: _answerState(state, item, i),
      onTap:
          enabled &&
              state.phase == QuizGamePhase.answering &&
              state.help.removedChoice != i
          ? () => context.read<QuizGameCubit>().answer(i)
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
      continueLabel: texts.of(QuizTextKeys.questionContinuer),
      onContinue: () async {
        final cubit = context.read<QuizGameCubit>();
        await chrome.beforeNext?.call(context, state);
        if (!cubit.isClosed) cubit.next();
      },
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
    return Padding(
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
            child: chrome.segmented
                ? QuizProgressSegments(
                    outcomes: [
                      for (final i in session.activeItemIndices)
                        ?session.firstOutcomes[i],
                    ],
                    total: session.activeItemIndices.length,
                  )
                : Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            value: state.number / session.queue.length,
                            minHeight: 10,
                            color: c.gold,
                            backgroundColor: c.track,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        texts.of(QuizTextKeys.jeuxRevisionCompteur, {
                          'n': state.number,
                          'total': session.queue.length,
                        }),
                        style: QuizTextStyles.poppins(
                          size: 14,
                          weight: FontWeight.w700,
                          color: c.inkSecondary,
                        ),
                      ),
                    ],
                  ),
          ),
          if (streak >= 2) ...[
            const SizedBox(width: 10),
            QuizStreakPill(streak: streak),
          ],
        ],
      ),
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
              background: c.gold.withValues(alpha: 0.6),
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
            item.question,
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
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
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

/// FunQVerset: the hint verse in Arabic and French.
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
    final french = verses.french(surah, ayah);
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
              foreground: c.greenDark,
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
              if (french != null) ...[
                Divider(color: c.warmBorder, height: 24),
                Text(
                  french,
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
