import 'dart:async';
import 'dart:developer';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;
import 'package:uuid/uuid.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_motion.dart';
import '../../../core/quiz/quiz_sounds.dart';
import '../../../domain/entities/quiz/duel_match.dart';
import '../../../domain/entities/quiz/progress/knowledge_key.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_effects.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_swap.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

/// The duel, two players on one phone laid flat: FunDuelPret, FunDuelVis,
/// FunDuelVisRes, FunDuelPause and FunDuelFin. The top half is turned to the
/// second player.
class DuelGamePage extends StatelessWidget {
  static const String routeName = '/quiz-duel-jeu';

  const DuelGamePage({super.key, required this.arguments, this.services});

  final DuelGameArguments arguments;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(DuelRules, List<QuizItem>, QuizTexts, QuizSounds?)>(
      load: () async => (
        (await services.rules.rules()).duel,
        await services.duel!.draw(
          theme: arguments.theme,
          count: arguments.count,
        ),
        await services.textsRepository.texts(),
        await services.activeSounds(),
      ),
      builder: (context, value, _) =>
          // Half a screen each: larger text would hide the answers. On a
          // tablet, flat between the players, small text is hard to read.
          MediaQuery.withClampedTextScaling(
            minScaleFactor: _isTablet(context) ? 1.3 : 0,
            maxScaleFactor: 1.3,
            child: _DuelGame(
              arguments: arguments,
              duel: services.duel!,
              rules: value.$1,
              items: value.$2,
              texts: value.$3,
              sounds: value.$4,
            ),
          ),
    );
  }
}

bool _isTablet(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width >= 600 && size.height >= 900;
}

class _DuelGame extends StatefulWidget {
  const _DuelGame({
    required this.arguments,
    required this.duel,
    required this.rules,
    required this.items,
    required this.texts,
    required this.sounds,
  });

  final DuelGameArguments arguments;
  final DuelServices duel;
  final DuelRules rules;
  final List<QuizItem> items;
  final QuizTexts texts;
  final QuizSounds? sounds;

  @override
  State<_DuelGame> createState() => _DuelGameState();
}

class _DuelGameState extends State<_DuelGame>
    with SingleTickerProviderStateMixin {
  late DuelMatch _match = DuelMatch(items: widget.items, rules: widget.rules);
  late String _id = const Uuid().v4();

  /// Asked since the page opened: a rematch asks others.
  late final Set<KnowledgeKey> _seen = {
    for (final item in widget.items) item.knowledgeKey,
  };
  bool _drawing = false;

  // The frame clock only moves forward, whatever the time of the phone.
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// Left before the question on screen is in place: its time starts after.
  Duration _arriving = Duration.zero;
  late final AppLifecycleListener _lifecycle;

  QuizTexts get _texts => widget.texts;

  @override
  void initState() {
    super.initState();
    _logStart();
    _ticker = createTicker(_tick)..start();
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    unawaited(
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    );
    unawaited(widget.duel.keepAwake(true));
  }

  @override
  void dispose() {
    _ticker.dispose();
    _lifecycle.dispose();
    unawaited(SystemChrome.setPreferredOrientations([]));
    unawaited(widget.duel.keepAwake(false));
    super.dispose();
  }

  void _tick(Duration elapsed) {
    var step = elapsed - _last;
    _last = elapsed;
    if (_match.phase != DuelPhase.question) {
      _arriving = Duration.zero;
    } else if (_arriving > Duration.zero && !_match.paused) {
      final wait = step < _arriving ? step : _arriving;
      _arriving -= wait;
      step -= wait;
    }
    final before = (_match.phase, _match.number, _seconds);
    _match.tick(step);
    _sound(before.$1);
    if (before == (_match.phase, _match.number, _seconds)) return;
    if (_match.number != before.$2) {
      _arriving = QuizMotion.reduced(context)
          ? QuizMotion.fade
          : QuizMotion.turn;
    }
    setState(() {});
    if (_match.phase == DuelPhase.finished) unawaited(_save());
  }

  int get _seconds => (_match.remaining.inMilliseconds / 1000).ceil();

  void _logStart() => analytics.logEvent(AnalyticsEvents.quizStart, {
    'game': 'duel',
    'resumed': false,
  });

  Future<void> _save() async {
    analytics.logEvent(AnalyticsEvents.quizComplete, {
      'game': 'duel',
      'answered': _match.items.length,
    });
    try {
      await widget.duel.save(
        id: _id,
        theme: widget.arguments.theme,
        match: _match,
      );
    } catch (error, stackTrace) {
      // The players still see their result.
      log('Duel not saved', error: error, stackTrace: stackTrace);
    }
  }

  void _pause() {
    if (mounted) setState(_match.pause);
  }

  void _answer(DuelPlayer player, int choice, Duration at) {
    final before = _match.phase;
    setState(() => _match.answer(player, choice, at: at));
    _sound(before);
  }

  /// One sound for both players: right as soon as one of them found it.
  void _sound(DuelPhase before) {
    if (before != DuelPhase.question || _match.phase != DuelPhase.result) {
      return;
    }
    final found = DuelPlayer.values.any((p) => _match.points(p).right > 0);
    unawaited(widget.sounds?.play(found ? QuizSound.right : QuizSound.wrong));
  }

  Future<void> _rematch() async {
    if (_drawing) return;
    _drawing = true;
    try {
      final items = await widget.duel.draw(
        theme: widget.arguments.theme,
        count: widget.arguments.count,
        seen: _seen,
      );
      if (!mounted) return;
      setState(() {
        _match = DuelMatch(items: items, rules: widget.rules);
        _id = const Uuid().v4();
        _logStart();
        _seen.addAll(items.map((item) => item.knowledgeKey));
      });
    } finally {
      _drawing = false;
    }
  }

  String _name(DuelPlayer player) {
    final (one, two) = widget.arguments.names;
    final name = player == DuelPlayer.one ? one : two;
    if (name.isNotEmpty) return name;
    return _texts.of(
      player == DuelPlayer.one ? QuizTextKeys.duelNom1 : QuizTextKeys.duelNom2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final playing =
        _match.phase == DuelPhase.question || _match.phase == DuelPhase.result;
    final insets = MediaQuery.viewPaddingOf(context);
    return PopScope(
      // Leaving goes through the pause and « Arrêter le duel ».
      canPop: !playing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pause();
      },
      child: Scaffold(
        backgroundColor: c.surface,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: c.statusBar,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                children: [
                  Expanded(
                    child: RotatedBox(
                      quarterTurns: 2,
                      child: _half(DuelPlayer.two, insets.top),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(child: _half(DuelPlayer.one, insets.bottom)),
                ],
              ),
              if (!_match.paused) _middle(c, playing),
            ],
          ),
        ),
      ),
    );
  }

  /// The gold pill between the halves, with the pause button.
  Widget _middle(QuizColors c, bool playing) {
    final link = _match.item.link;
    final pill = switch (_match.phase) {
      DuelPhase.ready => _Pill(
        title: _texts.of(QuizTextKeys.duelPrets),
        subtitle: _texts.of(QuizTextKeys.duelNQuestions, {
          'n': _match.items.length,
        }),
      ),
      DuelPhase.question => _Pill.twice(
        '${_seconds ~/ 60}:${'${_seconds % 60}'.padLeft(2, '0')}',
        key: const ValueKey('duel-time'),
      ),
      DuelPhase.result => _Pill.twice(
        const {'recits', 'devine'}.contains(_match.item.game)
            ? _texts.of(QuizTextKeys.duelVerset, {
                'ref': '${link.surah}:${link.ayah}',
              })
            : _question(),
      ),
      DuelPhase.finished => _Pill(
        title: _texts.of(QuizTextKeys.duelFin),
        subtitle: _texts.of(QuizTextKeys.duelScore, {
          'a': _match.score(DuelPlayer.one),
          'b': _match.score(DuelPlayer.two),
        }),
      ),
    };
    return SizedBox(
      width: 228,
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          pill,
          if (playing)
            Align(
              alignment: Alignment.centerRight,
              child: Material(
                color: c.surface,
                shape: const CircleBorder(),
                elevation: 3,
                child: IconButton(
                  key: const ValueKey('duel-pause'),
                  onPressed: _pause,
                  tooltip: _texts.of(QuizTextKeys.duelPauseBouton),
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  icon: Icon(Icons.pause_rounded, color: c.green, size: 22),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _question() => _texts.of(QuizTextKeys.duelQuestion, {
    'n': _match.number,
    'total': _match.items.length,
  });

  Widget _half(DuelPlayer player, double edge) {
    final (background, ink) = QuizColors.of(context).recitTiles[player.index];
    return Container(
      key: ValueKey('duel-half-${player.index + 1}'),
      color: background,
      width: double.infinity,
      // Clear of the pill in the middle, and of the notch.
      padding: QuizLayout.padding(
        context,
        EdgeInsets.fromLTRB(16, 26, 16, 4 + edge),
      ),
      child: _match.paused
          ? _paused(ink)
          : switch (_match.phase) {
              DuelPhase.ready => _ready(player, ink),
              DuelPhase.finished => _finished(player, ink),
              _ => LayoutBuilder(
                builder: (context, constraints) => _playing(
                  player,
                  ink,
                  tight: constraints.maxHeight < _tightHalf,
                  roomy: constraints.maxHeight >= _roomyHalf,
                  width: constraints.maxWidth,
                ),
              ),
            },
    );
  }

  Widget _centered(List<Widget> children) => Center(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: children,
      ),
    ),
  );

  Widget _title(String text, Color color) => Text(
    text,
    textAlign: TextAlign.center,
    style: QuizTextStyles.poppins(
      size: 25,
      weight: FontWeight.w800,
      color: color,
    ),
  );

  Widget _caption(String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: QuizTextStyles.poppins(
      size: 14,
      color: QuizColors.of(context).inkSecondary,
    ),
  );

  Widget _ready(DuelPlayer player, Color ink) {
    final ready = _match.isReady(player);
    return _centered([
      DuelAvatar(text: _initial(player), color: ink, size: 64),
      _title(_name(player), QuizColors.of(context).ink),
      _caption(_texts.of(QuizTextKeys.duelPretAide)),
      Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: QuizPrimaryButton(
          key: ValueKey('duel-ready-${player.index + 1}'),
          tone: _tone(player),
          icon: ready ? Icons.check_rounded : null,
          label: _texts.of(
            ready ? QuizTextKeys.duelPretFait : QuizTextKeys.duelPret,
          ),
          onPressed: ready
              ? null
              : () => setState(() => _match.setReady(player)),
        ),
      ),
    ]);
  }

  String _initial(DuelPlayer player) =>
      _name(player).characters.first.toUpperCase();

  static QuizButtonTone _tone(DuelPlayer player) =>
      player == DuelPlayer.one ? QuizButtonTone.green : QuizButtonTone.revision;

  Widget _paused(Color ink) => _centered([
    Icon(Icons.pause_circle_filled_rounded, size: 44, color: ink),
    _title(_texts.of(QuizTextKeys.dialoguesDuelPause), ink),
    _caption(
      _texts.of(QuizTextKeys.dialoguesDuelPauseTexte, {
        'q': _match.number,
        'total': _match.items.length,
      }),
    ),
    QuizPrimaryButton(
      label: _texts.of(QuizTextKeys.dialoguesReprendre),
      onPressed: () => setState(_match.resume),
    ),
    QuizTextButton(
      label: _texts.of(QuizTextKeys.dialoguesArreterDuel),
      color: QuizColors.of(context).onError,
      onPressed: () => Navigator.of(context).pop(),
    ),
  ]);

  Widget _finished(DuelPlayer player, Color ink) {
    final c = QuizColors.of(context);
    final won = _match.winner == player;
    final tied = _match.winner == null;
    final view = _centered([
      QuizStep.pop(
        order: 0,
        child: Icon(
          tied
              ? Icons.handshake_rounded
              : won
              ? Icons.emoji_events_rounded
              : Icons.star_rounded,
          size: 48,
          color: c.goldStroke,
        ),
      ),
      _title(
        tied
            ? _texts.of(QuizTextKeys.duelEgalite)
            : _texts.of(
                won ? QuizTextKeys.duelVictoire : QuizTextKeys.duelBienJoue,
                {'nom': _name(player)},
              ),
        ink,
      ),
      QuizStep(
        order: 3,
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 6,
          children: [
            _Figure(
              _texts.of(QuizTextKeys.duelPts, {'n': _match.score(player)}),
              ink,
            ),
            _Figure(
              _texts.of(QuizTextKeys.duelJustes, {
                'n': _match.correct(player),
                'total': _match.items.length,
              }),
              c.ink,
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: QuizPrimaryButton(
          key: ValueKey('duel-again-${player.index + 1}'),
          tone: _tone(player),
          icon: Icons.replay_rounded,
          label: _texts.of(QuizTextKeys.duelRevanche),
          onPressed: _rematch,
        ),
      ),
      if (player == DuelPlayer.one)
        QuizTextButton(
          key: const ValueKey('duel-leave'),
          label: _texts.of(QuizTextKeys.duelTerminer),
          color: ink,
          onPressed: () => Navigator.of(context).pop(),
        ),
    ]);
    return QuizStage.result(child: won ? SurahConfetti(child: view) : view);
  }

  /// Under this height, a half gives up its comfort to show a verse and
  /// its three answers without scrolling.
  static const _tightHalf = 330.0;

  /// From this height, larger answers and verses.
  static const _roomyHalf = 385.0;

  Widget _playing(
    DuelPlayer player,
    Color ink, {
    required bool tight,
    required bool roomy,
    required double width,
  }) {
    final c = QuizColors.of(context);
    final item = _match.item;
    final result = _match.phase == DuelPhase.result;
    final choice = _match.choice(player);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 8,
          children: [
            DuelAvatar(text: _initial(player), color: ink, size: 24),
            Expanded(
              child: Text(
                _name(player),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: QuizTextStyles.poppins(
                  size: 15,
                  height: 1.3,
                  weight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
            ),
            Text(
              _question(),
              style: QuizTextStyles.poppins(size: 12, color: c.inkSecondary),
            ),
            _Score(
              score: _match.score(player),
              width: width,
              child: Text(
                '${_match.score(player)}',
                key: ValueKey('duel-score-${player.index + 1}'),
                style: QuizTextStyles.poppins(
                  size: 19,
                  weight: FontWeight.w800,
                  height: 1.3,
                  color: ink,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: tight ? 2 : 4),
        Flexible(
          child: QuizSwap(
            id: _match.number,
            duration: QuizMotion.turn,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    key: ValueKey(
                      'duel-scroll-${player.index + 1}-${_match.number}',
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: roomy
                          ? 9
                          : !tight
                          ? 6
                          : result
                          ? 2
                          : 4,
                      children: [
                        if (item.game == 'devine')
                          Text(
                            [
                              for (
                                var ayah = item.link.ayah;
                                ayah <= item.link.ayahEnd;
                                ayah++
                              )
                                quran.getVerse(item.link.surah, ayah),
                            ].join(' ۝ '),
                            key: ValueKey('duel-verse-${player.index + 1}'),
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.arabic(
                              size: tight
                                  ? 18
                                  : roomy
                                  ? 23
                                  : 21,
                              color: c.ink,
                            ).copyWith(height: tight ? 1.4 : 1.5),
                          ),
                        Text(
                          frenchSpaces(item.question),
                          style: QuizTextStyles.poppins(
                            size: 15,
                            weight: FontWeight.w700,
                            height: 1.3,
                            color: c.ink,
                          ),
                        ),
                        for (final (index, option) in item.choices.indexed)
                          _Answer(
                            key: ValueKey(
                              'duel-${player.index + 1}-${_match.number}-$index',
                            ),
                            letter: String.fromCharCode(65 + index),
                            text: option.text,
                            // Nothing to touch any more: room for the result.
                            minHeight: tight && result
                                ? 38
                                : roomy
                                ? 50
                                : 44,
                            // The choice stays hidden until the result: the other
                            // player sees this half too.
                            state: !result
                                ? choice == null
                                      ? _AnswerState.open
                                      : _AnswerState.dimmed
                                : option.correct
                                ? _AnswerState.right
                                : index == choice
                                ? _AnswerState.wrong
                                : _AnswerState.dimmed,
                            onAnswer: result || choice != null
                                ? null
                                : (at) => _answer(player, index, at),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: tight ? 2 : 4),
                if (result)
                  QuizPop(
                    alignment: Alignment.center,
                    child: _resultBar(c, player, choice),
                  )
                else if (choice != null)
                  _hint(
                    _texts.of(QuizTextKeys.duelEnvoyee, {
                      'nom': _name(player.other),
                    }),
                    ink,
                  )
                else if (widget.rules.speedBonus > 0 && !tight)
                  _hint(
                    _texts.of(QuizTextKeys.duelRapidite, {
                      'n': widget.rules.speedBonus,
                    }),
                    c.inkSecondary,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _hint(String text, Color color) => Text(
    text,
    style: QuizTextStyles.poppins(
      size: 12,
      weight: FontWeight.w600,
      color: color,
    ),
  );

  Widget _resultBar(QuizColors c, DuelPlayer player, int? choice) {
    final points = _match.points(player);
    final right = points.right > 0;
    final style = QuizTextStyles.poppins(
      size: 14,
      weight: FontWeight.w700,
      height: 1.3,
      color: c.onFill,
    );
    return Container(
      key: ValueKey('duel-result-${player.index + 1}'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: right ? c.successDeep : c.errorDeep,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        spacing: 8,
        children: [
          Icon(
            right ? Icons.check_rounded : Icons.close_rounded,
            color: c.onFill,
            size: 20,
          ),
          Expanded(
            child: Text(
              _texts.of(
                right
                    ? QuizTextKeys.duelBonne
                    : choice == null
                    ? QuizTextKeys.duelTemps
                    : QuizTextKeys.duelRate,
              ),
              style: style,
            ),
          ),
          Text(
            points.bonus > 0
                ? _texts.of(QuizTextKeys.duelPointsBonus, {
                    'n': points.right,
                    'b': points.bonus,
                  })
                : _texts.of(QuizTextKeys.duelPoints, {'n': points.right}),
            style: style,
          ),
        ],
      ),
    );
  }
}

/// A coloured disc with an initial or a number.
class DuelAvatar extends StatelessWidget {
  const DuelAvatar({
    super.key,
    required this.text,
    required this.color,
    required this.size,
  });

  final String text;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(
        text,
        textScaler: TextScaler.noScaling,
        style: QuizTextStyles.poppins(
          size: size * 0.45,
          weight: FontWeight.w800,
          color: QuizColors.of(context).surface,
        ),
      ),
    ),
  );
}

/// The score of a player. The points won leave the pill between the halves
/// and join it.
class _Score extends StatelessWidget {
  const _Score({required this.score, required this.width, required this.child});

  final int score;

  /// Of the half: the pill is in its middle, above it.
  final double width;
  final Widget child;

  static const double _dot = 14;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return QuizOnChange(
      value: score,
      // A rematch starts again from 0.
      when: (before, after) => (after! as int) > (before! as int),
      duration: QuizMotion.count,
      builder: (_, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (_, child) {
          final t = animation.value;
          final flight = const Interval(
            0,
            0.6,
            curve: Curves.easeInOut,
          ).transform(t);
          final jump = math.sin(const Interval(0.55, 1).transform(t) * math.pi);
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Transform.scale(scale: 1 + 0.3 * jump, child: child),
              if (t > 0 && flight < 1)
                Transform.translate(
                  offset:
                      Offset.lerp(
                        Offset(-width / 2, -26),
                        Offset.zero,
                        flight,
                      )! +
                      Offset(0, 14 * math.sin(flight * math.pi)),
                  child: Container(
                    width: _dot,
                    height: _dot,
                    decoration: BoxDecoration(
                      color: c.gold,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.goldDeep, width: 2),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: QuizColors.of(context).surface,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      text,
      style: QuizTextStyles.poppins(weight: FontWeight.w700, color: color),
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.title, required String this.subtitle});

  /// The same text for each player: the time must be read from both sides
  /// (upside down, 0:06 looks like 0:09).
  const _Pill.twice(this.title, {super.key}) : subtitle = null;

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final large = Text(
      title,
      style: QuizTextStyles.poppins(
        size: 18,
        weight: FontWeight.w800,
        height: 1.2,
        color: c.goldInk,
      ),
    );
    return Container(
      width: 116,
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [c.gold, c.goldDeep]),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: c.surface, width: 3),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          children: subtitle == null
              ? [
                  ExcludeSemantics(
                    child: RotatedBox(quarterTurns: 2, child: large),
                  ),
                  large,
                ]
              : [
                  large,
                  Text(
                    subtitle!,
                    style: QuizTextStyles.poppins(
                      size: 11,
                      weight: FontWeight.w700,
                      color: c.goldInk,
                    ),
                  ),
                ],
        ),
      ),
    );
  }
}

enum _AnswerState { open, dimmed, right, wrong }

class _Answer extends StatefulWidget {
  const _Answer({
    super.key,
    required this.letter,
    required this.text,
    required this.minHeight,
    required this.state,
    required this.onAnswer,
  });

  final String letter;
  final String text;
  final double minHeight;
  final _AnswerState state;

  /// Called with the time the finger touched the screen.
  final ValueChanged<Duration>? onAnswer;

  @override
  State<_Answer> createState() => _AnswerWidgetState();
}

class _AnswerWidgetState extends State<_Answer> {
  Duration? _touched;

  @override
  void didUpdateWidget(_Answer old) {
    super.didUpdateWidget(old);
    if (widget.state != _AnswerState.right || old.state == widget.state) return;
    // The bar of the result takes room: the right answer stays in sight.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final policy in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        unawaited(Scrollable.ensureVisible(context, alignmentPolicy: policy));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (fill, line, badge, letter) = switch (widget.state) {
      _AnswerState.right => (
        c.successBackground,
        c.success,
        c.success,
        c.onFill,
      ),
      _AnswerState.wrong => (c.errorBackground, c.error, c.error, c.onFill),
      _ => (c.surface, c.border, c.greenLight, c.green),
    };
    final onAnswer = widget.onAnswer;
    final reveal = QuizMotion.reduced(context)
        ? Duration.zero
        : QuizMotion.reveal;
    return Semantics(
      button: true,
      enabled: onAnswer != null,
      child: Listener(
        onPointerDown: (event) => _touched = event.timeStamp,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onAnswer == null
              ? null
              // Without a finger (screen reader): the current frame, on the
              // same clock.
              : () => onAnswer(
                  _touched ??
                      SchedulerBinding.instance.currentSystemFrameTimeStamp,
                ),
          child: AnimatedOpacity(
            opacity: widget.state == _AnswerState.dimmed ? 0.45 : 1,
            duration: reveal,
            // Its height changes at once, for the scroll above.
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: widget.minHeight),
              child: AnimatedContainer(
                duration: reveal,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: line, width: 2),
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: badge,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.letter,
                        textScaler: TextScaler.noScaling,
                        style: QuizTextStyles.poppins(
                          size: 13,
                          weight: FontWeight.w800,
                          color: letter,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        widget.text,
                        style: QuizTextStyles.poppins(
                          size: 14,
                          weight: FontWeight.w600,
                          height: 1.3,
                          color: c.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
