import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_motion.dart';
import 'quiz_effects.dart';
import 'quiz_text_styles.dart';

/// States of an answer.
enum QuizAnswerState {
  /// Can be chosen.
  normal,

  /// Touched, waiting for the result.
  selected,

  /// The right answer, after answering.
  correct,

  /// The answer touched, when it is wrong.
  wrong,

  /// Taken away by « Retirer une réponse », or another answer after the
  /// result.
  removed,
}

/// Colours of a [QuizAnswerState].
class _Look {
  final Color border;
  final Color fill;
  final Color letterFill;
  final Color letterInk;
  final Color textInk;

  const _Look(
    this.border,
    this.fill,
    this.letterFill,
    this.letterInk,
    this.textInk,
  );

  factory _Look.of(QuizAnswerState state, QuizColors c) => switch (state) {
    QuizAnswerState.normal => _Look(
      c.border,
      c.surface,
      c.greenLight,
      c.green,
      c.ink,
    ),
    QuizAnswerState.selected => _Look(
      c.green,
      c.greenLight,
      c.greenFill,
      c.onFill,
      c.ink,
    ),
    QuizAnswerState.correct => _Look(
      c.success,
      c.successBackground,
      c.success,
      c.onFill,
      c.ink.withValues(alpha: 0.6),
    ),
    QuizAnswerState.wrong => _Look(
      c.error,
      c.errorBackground,
      c.error,
      c.onFill,
      c.ink.withValues(alpha: 0.6),
    ),
    QuizAnswerState.removed => _Look(
      c.border.withValues(alpha: 0.6),
      c.surface.withValues(alpha: 0.6),
      c.disabled,
      c.onDisabled,
      c.onDisabled,
    ),
  };

  static _Look lerp(_Look a, _Look b, double t) => _Look(
    Color.lerp(a.border, b.border, t)!,
    Color.lerp(a.fill, b.fill, t)!,
    Color.lerp(a.letterFill, b.letterFill, t)!,
    Color.lerp(a.letterInk, b.letterInk, t)!,
    Color.lerp(a.textInk, b.textInk, t)!,
  );
}

/// An answer in relief with its letter (A, B, C), replaced by a check or a
/// cross with the result.
///
/// It goes down under the finger and stays down until the result, whose
/// colour then fills it from its letter.
class QuizAnswerButton extends StatefulWidget {
  final String letter;
  final String text;
  final QuizAnswerState state;

  /// Null when the answer cannot be touched (after the first touch, or
  /// removed).
  final VoidCallback? onTap;

  /// A verse in Arabic: right to left, in the Quran font.
  final bool arabic;

  /// Smaller text: a long verse among the answers.
  final bool compact;

  /// Under the text (« Sourate 78 »).
  final String? subtitle;

  /// At the end of the line: the Arabic name of a surah.
  final String? arabicName;

  /// A verse or its translation: only the frame around it moves.
  final bool quran;

  const QuizAnswerButton({
    super.key,
    required this.letter,
    required this.text,
    this.state = QuizAnswerState.normal,
    this.onTap,
    this.arabic = false,
    this.compact = false,
    this.subtitle,
    this.arabicName,
    this.quran = false,
  });

  @override
  State<QuizAnswerButton> createState() => _QuizAnswerButtonState();
}

class _QuizAnswerButtonState extends State<QuizAnswerButton>
    with TickerProviderStateMixin {
  static const double _relief = 4;
  static const double _border = 2;
  static const double _letterSize = 34;
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 12,
  );

  /// 1: down.
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: QuizMotion.press,
    animationBehavior: AnimationBehavior.preserve,
    value: widget.state == QuizAnswerState.selected ? 1 : 0,
  );

  /// From [_previous] to the state of the widget.
  late final AnimationController _change = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  late QuizAnswerState _previous = widget.state;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = QuizMotion.reduced(context);
  }

  @override
  void didUpdateWidget(QuizAnswerButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final state = widget.state;
    if (oldWidget.state == state && oldWidget.text == widget.text) return;
    if (state == QuizAnswerState.normal || oldWidget.text != widget.text) {
      // Another question.
      _previous = state;
      _change.value = 1;
      _press.value = 0;
      return;
    }
    _previous = oldWidget.state;
    _reduced = QuizMotion.reduced(context);
    _change
      ..duration = _reduced
          ? QuizMotion.fade
          : state == QuizAnswerState.selected
          ? QuizMotion.press
          : QuizMotion.pop
      ..forward(from: 0);
    if (state == QuizAnswerState.selected) {
      _press.forward();
    } else {
      _press.reverse();
    }
  }

  @override
  void dispose() {
    _press.dispose();
    _change.dispose();
    super.dispose();
  }

  bool get _answered =>
      widget.state == QuizAnswerState.correct ||
      widget.state == QuizAnswerState.wrong;

  /// The answer touched, now right or wrong. The right one the player did
  /// not touch lights up after it.
  bool get _chosen => _previous == QuizAnswerState.selected;

  double _at(double start, double end, [Curve curve = Curves.easeOut]) =>
      Interval(start, end, curve: curve).transform(_change.value);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: widget.onTap != null,
    selected: widget.state == QuizAnswerState.selected,
    label: widget.subtitle == null
        ? '${widget.letter}. ${widget.text}'
        : '${widget.letter}. ${widget.text}, ${widget.subtitle}',
    excludeSemantics: true,
    onTap: widget.onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _press.forward(),
      onTapUp: widget.onTap == null ? null : (_) => _press.reverse(),
      onTapCancel: widget.onTap == null ? null : _press.reverse,
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_press, _change]),
        builder: (context, _) => _button(context),
      ),
    ),
  );

  Widget _button(BuildContext context) {
    final c = QuizColors.of(context);
    final before = _Look.of(_previous, c);
    final after = _Look.of(widget.state, c);
    final still = _change.isCompleted;
    final moves = !still && !_reduced;
    final late = moves && _answered && !_chosen;
    // How far the new colour is, how much of the mark is drawn.
    final filled = still || _reduced
        ? _change.value
        : late
        ? _at(0.35, 0.9)
        : _at(0, 0.6);
    final drawn = !_answered
        ? 0.0
        : still || _reduced
        ? 1.0
        : late
        ? _at(0.6, 1)
        : _at(0.3, 0.9);
    // The verdict turns the frame and the letter at once: a green that fades
    // into a red goes through brown.
    final verdict = moves && _answered && filled > 0;
    final mixed = _Look.lerp(before, after, filled);
    final look = verdict
        ? _Look(
            after.border,
            before.fill,
            after.letterFill,
            mixed.letterInk,
            mixed.textInk,
          )
        : mixed;

    var shake = 0.0;
    var scale = 1.0;
    if (moves && _chosen) {
      final t = _change.value;
      if (widget.state == QuizAnswerState.wrong) {
        shake = 6 * math.sin(t * 6 * math.pi) * (1 - t);
      } else if (widget.state == QuizAnswerState.correct) {
        scale = 1 + 0.025 * math.sin(_at(0.2, 0.9, Curves.linear) * math.pi);
      }
    }
    final down = _reduced ? 0.0 : (_relief - 1) * _press.value;
    final movement = Matrix4.translationValues(shake, down, 0)
      ..scaleByDouble(scale, scale, 1, 1);

    return Stack(
      children: [
        Positioned.fill(
          child: Transform(
            transform: movement,
            alignment: Alignment.center,
            child: Container(
              decoration: BoxDecoration(
                color: look.fill,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: look.border, width: _border),
                boxShadow: [
                  BoxShadow(
                    color: look.border,
                    offset: Offset(0, _relief - down),
                  ),
                ],
              ),
              child: CustomPaint(
                painter: verdict
                    ? _FillPainter(color: after.fill, progress: filled)
                    : null,
              ),
            ),
          ),
        ),
        Transform(
          transform: widget.quran ? Matrix4.identity() : movement,
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: _padding,
              child: _content(
                context,
                c,
                look,
                drawn: drawn,
                letterShown: _answered ? 1 - filled : 1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _content(
    BuildContext context,
    QuizColors c,
    _Look look, {
    required double drawn,
    required double letterShown,
  }) {
    final arabic = widget.arabic;
    final removed = widget.state == QuizAnswerState.removed;
    return Row(
      children: [
        Container(
          width: _letterSize,
          height: _letterSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: look.letterFill,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (letterShown > 0)
                Text(
                  widget.letter,
                  // A mark, not a text to read: it stays in its square.
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.3),
                  style: QuizTextStyles.poppins(
                    weight: FontWeight.w700,
                    color: look.letterInk.withValues(
                      alpha: look.letterInk.a * letterShown,
                    ),
                  ),
                ),
              if (drawn > 0)
                QuizMark(
                  right: widget.state == QuizAnswerState.correct,
                  color: c.onFill.withValues(
                    alpha: _reduced ? _change.value : 1,
                  ),
                  size: _letterSize - 8,
                  progress: AlwaysStoppedAnimation(drawn),
                ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _withArabicName(
            Column(
              crossAxisAlignment: arabic
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  arabic ? widget.text : frenchSpaces(widget.text),
                  textDirection: arabic ? TextDirection.rtl : null,
                  textAlign: arabic ? TextAlign.right : null,
                  style: arabic
                      ? QuizTextStyles.arabic(size: 23, color: look.textInk)
                      : QuizTextStyles.poppins(
                          size: widget.compact ? 14 : 16,
                          weight: FontWeight.w600,
                          color: look.textInk,
                          decoration: removed
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                ),
                if (widget.subtitle case final subtitle?)
                  Text(
                    subtitle,
                    style: QuizTextStyles.poppins(
                      size: 12.5,
                      color: removed ? look.textInk : c.inkSecondary,
                    ),
                  ),
              ],
            ),
            look.textInk,
          ),
        ),
      ],
    );
  }

  /// The Arabic name at the end of the line, or on a line of its own when
  /// a large font leaves no room.
  Widget _withArabicName(Widget label, Color ink) {
    final name = widget.arabicName;
    if (name == null) return label;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      children: [
        label,
        Text(
          name,
          textDirection: TextDirection.rtl,
          style: QuizTextStyles.arabic(size: 22, color: ink),
        ),
      ],
    );
  }
}

/// The colour of the result, which grows from the letter of the answer.
class _FillPainter extends CustomPainter {
  final Color color;
  final double progress;

  const _FillPainter({required this.color, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final letter = Offset(
      _QuizAnswerButtonState._padding.left -
          _QuizAnswerButtonState._border +
          _QuizAnswerButtonState._letterSize / 2,
      size.height / 2,
    );
    canvas
      ..clipRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)),
      )
      ..drawCircle(
        letter,
        (size.bottomRight(Offset.zero) - letter).distance * progress,
        Paint()..color = color,
      );
  }

  @override
  bool shouldRepaint(_FillPainter old) =>
      old.color != color || old.progress != progress;
}
