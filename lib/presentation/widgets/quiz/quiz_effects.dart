import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_motion.dart';

/// Plays once, when it appears.
class QuizArrival extends StatefulWidget {
  /// With « Réduire les animations », [reduced] is true and the animation
  /// lasts [QuizMotion.fade], or does not play without [fades].
  final Widget Function(
    BuildContext context,
    Animation<double> animation,
    bool reduced,
  )
  builder;

  final Duration duration;
  final bool fades;

  /// Goes to the end at once when it notifies.
  final Listenable? skip;

  const QuizArrival({
    super.key,
    required this.builder,
    required this.duration,
    this.fades = false,
    this.skip,
  });

  @override
  State<QuizArrival> createState() => _QuizArrivalState();
}

class _QuizArrivalState extends State<QuizArrival>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    // [_reduced] decides, not the speed of the animations of the phone.
    animationBehavior: AnimationBehavior.preserve,
  );
  late final bool _reduced = QuizMotion.reduced(context);
  bool _started = false;

  @override
  void initState() {
    super.initState();
    widget.skip?.addListener(_finish);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (_reduced && !widget.fades) {
      _controller.value = 1;
    } else {
      _controller
        ..duration = _reduced ? QuizMotion.fade : widget.duration
        ..forward();
    }
  }

  void _finish() => _controller.value = 1;

  @override
  void dispose() {
    widget.skip?.removeListener(_finish);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _controller, _reduced);
}

/// Comes up from the bottom of a column, which gives it its place little
/// by little.
class QuizRise extends StatelessWidget {
  final Widget child;
  final Listenable? skip;

  const QuizRise({super.key, required this.child, this.skip});

  @override
  Widget build(BuildContext context) => QuizArrival(
    duration: QuizMotion.rise,
    fades: true,
    skip: skip,
    builder: (_, animation, reduced) => reduced
        ? FadeTransition(opacity: animation, child: child)
        : ClipRect(
            child: AnimatedBuilder(
              animation: animation,
              child: child,
              builder: (_, child) => Align(
                alignment: Alignment.topCenter,
                heightFactor: QuizMotion.enter.transform(animation.value),
                child: child,
              ),
            ),
          ),
  );
}

/// A verse in something that moves: it stays hidden until everything is in
/// place, then fades in.
class QuizVerseArrival extends StatelessWidget {
  final Widget child;

  const QuizVerseArrival({super.key, required this.child});

  @override
  Widget build(BuildContext context) => QuizArrival(
    duration: QuizMotion.rise + QuizMotion.fade,
    fades: true,
    builder: (_, animation, reduced) => FadeTransition(
      opacity: reduced
          ? animation
          : animation.drive(CurveTween(curve: const Interval(0.6, 1))),
      child: child,
    ),
  );
}

/// A title that jumps into place.
class QuizPop extends StatelessWidget {
  final Widget child;
  final Alignment alignment;

  const QuizPop({
    super.key,
    required this.child,
    this.alignment = Alignment.centerLeft,
  });

  @override
  Widget build(BuildContext context) => QuizArrival(
    duration: QuizMotion.pop,
    builder: (_, animation, _) => ScaleTransition(
      alignment: alignment,
      scale: animation.drive(
        Tween(begin: 0.7, end: 1.0).chain(CurveTween(curve: QuizMotion.bounce)),
      ),
      child: child,
    ),
  );
}

/// Jumps once each time [value] changes.
class QuizHop extends StatefulWidget {
  final Object value;
  final Widget child;

  const QuizHop({super.key, required this.value, required this.child});

  @override
  State<QuizHop> createState() => _QuizHopState();
}

class _QuizHopState extends State<QuizHop> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: QuizMotion.pop,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void didUpdateWidget(QuizHop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !QuizMotion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (_, child) {
      final up = math.sin(_controller.value * math.pi);
      return Transform.translate(
        offset: Offset(0, -5 * up),
        child: Transform.scale(scale: 1 + 0.12 * up, child: child),
      );
    },
  );
}

/// A check or a cross, drawn as by hand while [progress] goes on.
class QuizMark extends StatelessWidget {
  final bool right;
  final Color color;
  final double size;
  final Animation<double> progress;

  const QuizMark({
    super.key,
    required this.right,
    required this.color,
    required this.size,
    this.progress = const AlwaysStoppedAnimation(1),
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _MarkPainter(right: right, color: color, progress: progress),
  );
}

/// A [QuizMark] that draws itself when it appears.
class QuizDrawnMark extends StatelessWidget {
  final bool right;
  final Color color;
  final double size;

  const QuizDrawnMark({
    super.key,
    required this.right,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) => QuizArrival(
    duration: QuizMotion.pop,
    builder: (_, animation, _) =>
        QuizMark(right: right, color: color, size: size, progress: animation),
  );
}

class _MarkPainter extends CustomPainter {
  final bool right;
  final Color color;
  final Animation<double> progress;

  _MarkPainter({
    required this.right,
    required this.color,
    required this.progress,
  }) : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress.value <= 0) return;
    Offset at(double x, double y) => Offset(x * size.width, y * size.height);
    final path = Path();
    if (right) {
      final [a, b, c] = [at(0.2, 0.53), at(0.41, 0.73), at(0.8, 0.29)];
      path
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(c.dx, c.dy);
    } else {
      for (final (from, to) in [
        (at(0.27, 0.27), at(0.73, 0.73)),
        (at(0.73, 0.27), at(0.27, 0.73)),
      ]) {
        path
          ..moveTo(from.dx, from.dy)
          ..lineTo(to.dx, to.dy);
      }
    }
    final metrics = path.computeMetrics().toList();
    var left =
        metrics.fold(0.0, (sum, metric) => sum + metric.length) *
        progress.value;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.13
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final metric in metrics) {
      if (left <= 0) break;
      canvas.drawPath(metric.extractPath(0, left), paint);
      left -= metric.length;
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.right != right || old.color != color || old.progress != progress;
}
