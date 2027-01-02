import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_motion.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/usecases/quiz/challenge_usecases.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/challenge_hearts.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_effects.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_pill.dart';
import '../../widgets/quiz/quiz_report_button.dart';
import '../../widgets/quiz/quiz_result_panel.dart';
import '../../widgets/quiz/quiz_sheet.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/tafsir_verse_chip.dart';
import 'challenge_end_page.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';

/// The surah a choice names, from [surahs] by name. Only for the general
/// questions: with « Quelle sourate veut dire la vache ? », its Arabic name
/// would be the answer.
int? challengeChoiceSurah(QuizItem item, int choice, Map<String, int> surahs) =>
    item.game != 'sourates' || item.context.containsKey('surah')
    ? null
    : surahs[item.choices[choice].text];

/// FunDefiQ, FunDefiVie and FunQuitDefi.
class ChallengeGamePage extends StatelessWidget {
  static const String routeName = '/quiz-defi-jeu';

  /// A right answer stays on screen this long, then the next question
  /// comes by itself.
  static const Duration rightAnswerDelay = Duration(seconds: 1);

  /// Longer out of the app, the game ends with its score.
  static const Duration longestAbsence = Duration(minutes: 5);

  const ChallengeGamePage({super.key, required this.arguments, this.services});

  final ChallengeGameArguments arguments;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    final challenge = services.challenge!;
    return QuizLoading<(QuizSession, QuizResources, Map<int, String>)>(
      load: () async => (
        await challenge.start(
          mode: arguments.mode,
          theme: arguments.theme,
          timer: arguments.timer,
        ),
        await services.resources(),
        (await challenge.load())!.names,
      ),
      builder: (context, value, _) => BlocProvider(
        create: (_) => QuizGameCubit(
          value.$1,
          record: challenge.record,
          saveHelp: services.saveHelp,
          clock: services.clock,
        ),
        child: _Challenge(
          resources: value.$2,
          names: value.$3,
          services: services,
        ),
      ),
    );
  }
}

class _Challenge extends StatefulWidget {
  const _Challenge({
    required this.resources,
    required this.names,
    required this.services,
  });

  final QuizResources resources;
  final Map<int, String> names;
  final QuizServices services;

  @override
  State<_Challenge> createState() => _ChallengeState();
}

class _ChallengeState extends State<_Challenge> {
  late final QuizGameCubit _cubit = context.read<QuizGameCubit>();
  late final AppLifecycleListener _lifecycle;
  late final Map<String, int> _surahs = {
    for (final entry in widget.names.entries) entry.value: entry.key,
  };

  /// Seconds of the timer; null without it.
  late final int? _seconds = ChallengeGame.of(
    _cubit.state.session,
  ).timerSeconds;

  /// End of the time of the question on screen, on the clock: it goes on
  /// while the app is in the background.
  DateTime? _deadline;
  Timer? _tick;
  Timer? _advance;
  DateTime? _leftAt;
  bool _left = false;
  final ValueNotifier<Duration> _remaining = ValueNotifier(Duration.zero);

  QuizTexts get _texts => widget.resources.texts;

  DateTime get _now => widget.services.clock.now();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _onHide, onShow: _onShow);
    _startTimer();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _tick?.cancel();
    _advance?.cancel();
    _remaining.dispose();
    super.dispose();
  }

  /// The time starts once the question is in place, after [entrance].
  void _startTimer({Duration entrance = Duration.zero}) {
    final seconds = _seconds;
    if (seconds == null) return;
    _deadline = _now.add(Duration(seconds: seconds) + entrance);
    _remaining.value = Duration(seconds: seconds);
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 200), (_) => _onTick());
  }

  void _onTick() {
    final deadline = _deadline;
    // Back after a long absence, the game ends instead.
    if (deadline == null || _leftAt != null) return;
    final left = deadline.difference(_now);
    final whole = Duration(seconds: _seconds ?? 0);
    _remaining.value = left.isNegative
        ? Duration.zero
        : left > whole
        ? whole
        : left;
    if (left <= Duration.zero) _cubit.timeOut();
  }

  void _stopTimer() {
    _tick?.cancel();
    _tick = null;
  }

  void _onHide() => _leftAt ??= _now;

  void _onShow() {
    final leftAt = _leftAt;
    _leftAt = null;
    if (leftAt == null) return;
    final away = _now.difference(leftAt);
    if (away > ChallengeGamePage.longestAbsence) {
      unawaited(_finish());
    } else if (_seconds == null) {
      _cubit.ignoreTime(away);
    } else if (_tick != null) {
      _onTick();
    }
  }

  void _onState(BuildContext context, QuizGameState state) {
    switch (state.phase) {
      case QuizGamePhase.answering:
        // An answer that could not be saved keeps its time.
        if (state.error == null) {
          _startTimer(
            entrance: QuizMotion.reduced(context)
                ? QuizMotion.fade
                : QuizMotion.turn,
          );
        } else if (_seconds != null && _tick == null) {
          _deadline = _now.add(_remaining.value + const Duration(seconds: 2));
          _tick = Timer.periodic(
            const Duration(milliseconds: 200),
            (_) => _onTick(),
          );
        }
      case QuizGamePhase.submitting:
        _stopTimer();
      case QuizGamePhase.result:
        if (state.outcome?.isCorrect ?? false) {
          _advance = Timer(ChallengeGamePage.rightAnswerDelay, _cubit.next);
        }
      case QuizGamePhase.finished:
        _showEnd(state.session);
    }
  }

  /// Ends the game now, with its score.
  Future<void> _finish() async {
    _stopTimer();
    _advance?.cancel();
    final session = await widget.services.challenge!.finish(
      _cubit.state.session.id,
    );
    if (mounted) _showEnd(session);
  }

  void _showEnd(QuizSession? session) {
    if (_left || !mounted) return;
    _left = true;
    final navigator = Navigator.of(context);
    // The sheet « Arrêter le défi ? » may be open.
    final route = ModalRoute.of(context);
    navigator.popUntil((r) => r == route || r.isFirst);
    if (session == null || !session.isCompleted) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(
        ChallengeEndPage.routeName,
        arguments: ChallengeEndArguments(session),
      );
    }
  }

  Future<void> _confirmQuit() async {
    final game = ChallengeGame.of(_cubit.state.session);
    final stop = await showQuizSheet<bool>(
      context: context,
      builder: (_) => QuitChallengeSheet(game: game, texts: _texts),
    );
    if (stop == true && mounted && !_left) await _finish();
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<QuizGameCubit, QuizGameState>(
        listenWhen: (previous, current) => previous.phase != current.phase,
        listener: _onState,
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _confirmQuit();
          },
          child: QuizQuestionView(
            texts: _texts,
            verses: widget.resources.verses,
            chrome: QuizQuestionChrome(
              helpsEnabled: false,
              vibrations: widget.resources.vibrations,
              sounds: widget.resources.sounds,
              header: _header,
              // Scrolls with the question when the text is large.
              questionLead: (_, _) => _ScoreCard(
                game: ChallengeGame.of(_cubit.state.session),
                texts: _texts,
              ),
              cardLabel: (state) => _label(state.item),
              cardArabic: _arabic,
              choiceSurah: (item, choice) =>
                  challengeChoiceSurah(item, choice, _surahs),
              keepsCard: (state) => state.outcome?.isCorrect ?? false,
              resultPanel: _result,
              footer: (context, _) => Text(
                _texts.of(QuizTextKeys.defiPasIndice),
                textAlign: TextAlign.center,
                style: QuizTextStyles.poppins(
                  size: 12.5,
                  color: QuizColors.of(context).inkSecondary,
                ),
              ),
            ),
            onClose: _confirmQuit,
          ),
        ),
      );

  String? _character(QuizItem? item) => widget.resources.catalog
      .recit(item?.context['recit_id'] ?? '')
      ?.character;

  /// Never the number nor the name of the surah: it may be the answer.
  String _label(QuizItem? item) => item?.game == 'recits'
      ? _texts.of(QuizTextKeys.defiCarteRecit, {
          'prophete': _character(item) ?? '',
        })
      : _texts.of(QuizTextKeys.defiCarteSourates);

  String _arabic(QuizItem item) => item.game == 'recits'
      ? widget.resources.catalog
                .recit(item.context['recit_id'] ?? '')
                ?.nameAr ??
            ''
      : _texts.of(QuizTextKeys.collectionQuestionArabe);

  Widget _header(BuildContext context, QuizGameState state) {
    final c = QuizColors.of(context);
    final game = ChallengeGame.of(state.session);
    final showingResult = state.phase == QuizGamePhase.result;
    final lost = showingResult && !(state.outcome?.isCorrect ?? true);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: c.statusBar,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            QuizColumn(
              maxWidth: QuizLayout.question(context),
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('quiz-close'),
                    onPressed: _confirmQuit,
                    icon: Icon(Icons.close_rounded, color: c.inkSecondary),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                  ),
                  ChallengeHearts(
                    left: game.livesLeft,
                    total: game.lives,
                    texts: _texts,
                  ),
                  if (lost) ...[
                    const SizedBox(width: 6),
                    const QuizPop(child: LostLifeBadge()),
                  ],
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: QuizPill(
                          text: _texts.of(QuizTextKeys.defiQuestionN, {
                            'n': state.number,
                          }),
                          background: c.surface,
                          foreground: c.ink,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (!lost)
              if (_seconds case final seconds?)
                _TimerBar(
                  remaining: _remaining,
                  seconds: seconds,
                  texts: _texts,
                ),
          ],
        ),
      ),
    );
  }

  Widget _result(BuildContext context, QuizGameState state, QuizItem item) {
    if ((state.outcome ?? AnswerOutcome.wrong).isCorrect) {
      return _RightStrip(texts: _texts);
    }
    final game = ChallengeGame.of(state.session);
    final flawless = game.mode == ChallengeMode.flawless;
    final link = item.link;
    final name = widget.names[link.surah];
    return QuizResultPanel(
      key: const ValueKey('result-panel'),
      success: false,
      title: _texts.of(
        state.chosenIndex == null
            ? QuizTextKeys.defiTempsEcoule
            : flawless
            ? QuizTextKeys.questionPresque
            : QuizTextKeys.bilansDefiViePerdue,
      ),
      subtitle: _texts.of(QuizTextKeys.questionBonneReponseEtait, {
        'reponse': item.correctChoice.text,
      }),
      explanation: item.explanation,
      reference: item.game == 'sourates' && name != null
          ? '$name · ${link.surah}:${link.ayah}'
          : widget.resources.verses.reference(
              link.surah,
              link.ayah,
              link.ayahEnd,
            ),
      tafsir: TafsirVerseChip(
        key: ValueKey('tafsir-${link.surah}-${link.ayah}'),
        surah: link.surah,
        ayah: link.ayah,
        label: _texts.of(QuizTextKeys.questionEcouterTafsir),
      ),
      noteTitle: flawless
          ? _texts.of(QuizTextKeys.defiSansFauteFin)
          : switch (game.livesLeft) {
              0 => _texts.of(QuizTextKeys.defiPlusDeVie),
              1 => _texts.of(QuizTextKeys.bilansDefiPlusQuUne),
              final n => _texts.of(QuizTextKeys.defiResteVies, {'n': n}),
            },
      note: _texts.of(QuizTextKeys.defiIraRevision),
      report: QuizReportButton(
        item: item,
        contentVersion: state.session.contentVersion,
        texts: _texts,
      ),
      continueLabel: _texts.of(QuizTextKeys.questionContinuer),
      onContinue: _cubit.next,
    );
  }
}

/// « 9 bonnes réponses · Record 12 », and how many are missing.
class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.game, required this.texts});

  final ChallengeGame game;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return QuizFlash(
      value: game.isNewRecord,
      color: c.gold,
      radius: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                QuizHop(
                  value: game.score,
                  child: Text(
                    texts.isSingular(game.score)
                        ? texts.of(QuizTextKeys.defiBonnesUne, {
                            'n': game.score,
                          })
                        : texts.of(QuizTextKeys.defiBonnes, {'n': game.score}),
                    style: QuizTextStyles.poppins(
                      size: 13,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                ),
                if (game.record > 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.emoji_events_outlined,
                        size: 16,
                        color: c.goldStroke,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        texts.of(QuizTextKeys.defiRecordCourt, {
                          'n': game.record,
                        }),
                        style: QuizTextStyles.poppins(
                          size: 13,
                          weight: FontWeight.w700,
                          color: c.onGold,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            if (game.record > 0) ...[
              const SizedBox(height: 8),
              // The card comes back with each question.
              QuizBar(
                value: (game.score / game.record).clamp(0, 1),
                fills: false,
                height: 8,
                color: game.isNewRecord ? c.gold : c.green,
                track: c.track,
              ),
            ],
            const SizedBox(height: 6),
            Text(
              game.record == 0
                  ? texts.of(QuizTextKeys.defiPremier)
                  : game.isNewRecord
                  ? texts.of(QuizTextKeys.defiBattu)
                  : texts.of(QuizTextKeys.defiEncore, {'n': game.toBeat}),
              style: QuizTextStyles.poppins(size: 12, color: c.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// The time left, red for the last five seconds.
class _TimerBar extends StatelessWidget {
  const _TimerBar({
    required this.remaining,
    required this.seconds,
    required this.texts,
  });

  final ValueNotifier<Duration> remaining;
  final int seconds;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return ValueListenableBuilder<Duration>(
      valueListenable: remaining,
      builder: (context, left, _) {
        final shown = (left.inMilliseconds / 1000).ceil();
        final color = shown <= 5 ? c.danger : c.green;
        return Padding(
          key: const ValueKey('defi-timer'),
          padding: QuizLayout.padding(
            context,
            const EdgeInsets.fromLTRB(20, 0, 20, 4),
            maxWidth: QuizLayout.question(context),
          ),
          child: Row(
            children: [
              Icon(Icons.timer_outlined, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: (left.inMilliseconds / (seconds * 1000)).clamp(0, 1),
                    minHeight: 8,
                    color: color,
                    backgroundColor: c.track,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                texts.of(QuizTextKeys.defiSecondes, {'n': shown}),
                style: QuizTextStyles.poppins(
                  size: 13,
                  weight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// « Bravo ! », for the second before the next question.
class _RightStrip extends StatelessWidget {
  const _RightStrip({required this.texts});

  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('defi-right'),
        width: double.infinity,
        color: c.successBackground,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                QuizDrawnMark(right: true, color: c.onSuccess, size: 24),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    texts.of(QuizTextKeys.questionBravo),
                    style: QuizTextStyles.poppins(
                      size: 16,
                      weight: FontWeight.w700,
                      color: c.onSuccess,
                    ),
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

/// FunQuitDefi. Pops true to end the game.
class QuitChallengeSheet extends StatelessWidget {
  const QuitChallengeSheet({
    super.key,
    required this.game,
    required this.texts,
  });

  final ChallengeGame game;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final score = game.score;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          texts.of(QuizTextKeys.dialoguesQuitterDefiTitre),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 22,
            weight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          texts.of(QuizTextKeys.dialoguesQuitterDefiTexte),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(size: 15, color: c.inkSecondary),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(
                switch (score) {
                  0 => texts.of(QuizTextKeys.defiQuitterScoreZero),
                  1 => texts.of(QuizTextKeys.defiQuitterScoreUn),
                  _ => texts.of(QuizTextKeys.defiQuitterScore, {'n': score}),
                },
                textAlign: TextAlign.center,
                style: QuizTextStyles.poppins(
                  size: 15,
                  weight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              if (game.isNewRecord || game.record > 0)
                Text(
                  game.isNewRecord
                      ? texts.of(QuizTextKeys.defiQuitterNouveau)
                      : texts.of(QuizTextKeys.defiQuitterRecord, {
                          'n': game.record,
                        }),
                  textAlign: TextAlign.center,
                  style: QuizTextStyles.poppins(
                    size: 13.5,
                    color: c.inkSecondary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        QuizPrimaryButton(
          label: texts.of(QuizTextKeys.dialoguesContinuerJouer),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        const SizedBox(height: 6),
        Center(
          child: QuizTextButton(
            key: const ValueKey('defi-stop'),
            label: texts.of(QuizTextKeys.defiQuitterTerminer),
            color: c.onError,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    );
  }
}
