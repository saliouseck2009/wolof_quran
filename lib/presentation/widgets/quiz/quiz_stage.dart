import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_motion.dart';
import '../../../core/quiz/quiz_sounds.dart';
import 'quiz_effects.dart';

/// A page whose blocks arrive one after the other, once, when it opens:
/// the [QuizStep]s, the [QuizCount]s, and what celebrates a medal follow
/// it. A touch puts everything in place.
///
/// Outside a stage, the same widgets are in place from the start.
class QuizStage extends StatefulWidget {
  const QuizStage({super.key, required this.child})
    : sounds = null,
      duration = QuizMotion.count,
      lead = Duration.zero;

  /// A result: its score has the time to go up, and its confetti the time
  /// to fall when it [celebrates].
  const QuizStage.result({
    super.key,
    bool celebrates = false,
    required this.child,
  }) : sounds = null,
       duration = celebrates
           ? const Duration(milliseconds: 1600)
           : const Duration(milliseconds: 1100),
       // The page fades in first: `QuizMotion.pageGone`.
       lead = const Duration(milliseconds: 130);

  /// A new medal: the coin first, then the texts. Its sound follows the
  /// coin, when the user wants [sounds].
  const QuizStage.medal({super.key, required this.sounds, required this.child})
    : duration = QuizMotion.medal,
      lead = const Duration(milliseconds: 650);

  final QuizSounds? sounds;
  final Duration duration;

  /// Before the first [QuizStep].
  final Duration lead;
  final Widget child;

  @override
  State<QuizStage> createState() => _QuizStageState();
}

class _QuizStageState extends State<QuizStage> {
  final ValueNotifier<int> _touches = ValueNotifier(0);

  /// Plays once: what the page learns later does not change its speed.
  late final Duration _duration = widget.duration;
  late final QuizSounds? _sounds = widget.sounds;

  @override
  void initState() {
    super.initState();
    unawaited(_sounds?.play(QuizSound.medal));
  }

  @override
  void dispose() {
    unawaited(_sounds?.stop());
    _touches.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => _touches.value++,
    child: QuizArrival(
      duration: _duration,
      fades: true,
      skip: _touches,
      builder: (_, animation, reduced) => QuizStageScope._(
        animation: animation,
        reduced: reduced,
        duration: _duration,
        lead: widget.lead,
        child: widget.child,
      ),
    ),
  );
}

class QuizStageScope extends InheritedWidget {
  const QuizStageScope._({
    required this.animation,
    required this.reduced,
    required this.duration,
    required this.lead,
    required super.child,
  });

  final Animation<double> animation;

  /// « Réduire les animations »: the blocks fade in together.
  final bool reduced;
  final Duration duration;
  final Duration lead;

  /// The stage around [context], null when nothing moves there.
  static QuizStageScope? moving(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<QuizStageScope>();
    return scope == null || scope.reduced ? null : scope;
  }

  /// A part of the stage, from [from] on.
  Animation<double> part(
    Duration from,
    Duration length, {
    Curve curve = QuizMotion.enter,
  }) {
    double at(Duration time) =>
        (time.inMicroseconds / duration.inMicroseconds).clamp(0.0, 1.0);
    return animation.drive(
      CurveTween(curve: Interval(at(from), at(from + length), curve: curve)),
    );
  }

  @override
  bool updateShouldNotify(QuizStageScope old) =>
      old.animation != animation || old.reduced != reduced;
}

enum _StepStyle { rises, pops, fades }

/// A block of a [QuizStage].
class QuizStep extends StatelessWidget {
  /// Comes up a little into its place.
  const QuizStep({super.key, required this.order, required this.child})
    : _style = _StepStyle.rises;

  /// Jumps into its place: a star, an emblem.
  const QuizStep.pop({super.key, required this.order, required this.child})
    : _style = _StepStyle.pops;

  /// Does not move: it shows a text of the Quran.
  const QuizStep.still({super.key, required this.order, required this.child})
    : _style = _StepStyle.fades;

  /// 0 comes first. After the [_last] one, they come together.
  final int order;
  final Widget child;
  final _StepStyle _style;

  static const int _last = 8;
  static const double _rise = 18;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<QuizStageScope>();
    if (scope == null) return child;
    if (scope.reduced) {
      return FadeTransition(opacity: scope.animation, child: child);
    }
    final from = scope.lead + QuizMotion.step * order.clamp(0, _last);
    final opacity = scope.part(from, QuizMotion.arrive);
    return switch (_style) {
      _StepStyle.fades => FadeTransition(opacity: opacity, child: child),
      _StepStyle.pops => FadeTransition(
        opacity: opacity,
        child: ScaleTransition(
          scale: scope
              .part(from, QuizMotion.pop, curve: QuizMotion.bounce)
              .drive(Tween(begin: 0.4, end: 1)),
          child: child,
        ),
      ),
      _StepStyle.rises => AnimatedBuilder(
        animation: opacity,
        child: FadeTransition(opacity: opacity, child: child),
        builder: (_, child) => Transform.translate(
          offset: Offset(0, _rise * (1 - opacity.value)),
          child: child,
        ),
      ),
    };
  }
}

/// Turns over on a [QuizStage], from [back] to [child].
class QuizFlip extends StatelessWidget {
  const QuizFlip({
    super.key,
    required this.order,
    required this.back,
    required this.child,
  });

  /// Starts with the [QuizStep] of the same order.
  final int order;
  final Widget back;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = QuizStageScope.moving(context);
    if (scope == null) return child;
    final turn = scope.part(
      scope.lead + QuizMotion.step * order.clamp(0, QuizStep._last),
      QuizMotion.pop,
      curve: Curves.easeInOut,
    );
    return AnimatedBuilder(
      animation: turn,
      builder: (_, _) {
        final front = turn.value >= 0.5;
        final angle = (front ? 1 - turn.value : turn.value) * math.pi;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.002)
            ..rotateY(angle),
          child: front ? child : ExcludeSemantics(child: back),
        );
      },
    );
  }
}

/// A number of a [QuizStage] that goes up to [value].
class QuizCount extends StatelessWidget {
  const QuizCount({
    super.key,
    required this.value,
    required this.builder,
    this.order = 0,
  });

  final int value;

  /// Starts with the [QuizStep] of the same order.
  final int order;
  final Widget Function(BuildContext context, int shown) builder;

  @override
  Widget build(BuildContext context) {
    final scope = QuizStageScope.moving(context);
    // A screen reader reads what is on screen: the right number, at once.
    if (scope == null || MediaQuery.accessibleNavigationOf(context)) {
      return builder(context, value);
    }
    final progress = scope.part(
      scope.lead + QuizMotion.step * order,
      QuizMotion.count,
    );
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) =>
          builder(context, (value * progress.value).round()),
    );
  }
}

/// A progress bar that fills when it appears, then slides to each new
/// value. Not for the rows of a long list: they would fill again each time
/// they come back on screen.
class QuizBar extends StatelessWidget {
  const QuizBar({
    super.key,
    required this.value,
    required this.height,
    required this.color,
    required this.track,
    this.fills = true,
  });

  final double value;

  /// False when it comes back often: it appears at its value.
  final bool fills;
  final double height;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height / 2),
    child: QuizFilling(
      value: value,
      fills: fills,
      builder: (_, shown) => LinearProgressIndicator(
        value: shown,
        minHeight: height,
        color: color,
        backgroundColor: track,
      ),
    ),
  );
}

/// Goes from 0 to [value] when it appears, then to each new value.
class QuizFilling extends StatelessWidget {
  const QuizFilling({
    super.key,
    required this.value,
    required this.builder,
    this.fills = true,
  });

  final double value;
  final bool fills;
  final Widget Function(BuildContext context, double shown) builder;

  @override
  Widget build(BuildContext context) {
    // On a stage, its block has to be there first.
    final staged = QuizStageScope.moving(context) != null;
    return TweenAnimationBuilder(
      tween: Tween(begin: fills ? 0.0 : null, end: value),
      duration: QuizMotion.reduced(context)
          ? Duration.zero
          : staged
          ? QuizMotion.count * 1.5
          : QuizMotion.count,
      curve: staged
          ? const Interval(1 / 3, 1, curve: QuizMotion.enter)
          : QuizMotion.enter,
      builder: (context, shown, _) => builder(context, shown),
    );
  }
}
