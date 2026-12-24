import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../core/quiz/quiz_motion.dart';

/// Passes from one content to the next when [id] changes: the old one
/// leaves, the new one comes.
///
/// What leaves is a picture. The old widgets are gone at once, as without
/// the animation: nothing is on screen twice, for a screen reader or for a
/// recitation that stops with its widget.
class QuizSwap extends StatefulWidget {
  final Object id;

  /// Slides to the side, the [QuizEntrance]s one after the other, or fades:
  /// a text of the Quran does not move. Null: always a fade, and the
  /// entrances inside follow the swap around this one.
  final bool? slides;

  /// The next change of [id] is shown at once: something around this
  /// widget already animates it.
  final bool animated;

  final Duration duration;

  /// Goes to the end at once when it notifies.
  final Listenable? skip;

  final Widget child;

  const QuizSwap({
    super.key,
    required this.id,
    required this.duration,
    required this.child,
    this.slides,
    this.animated = true,
    this.skip,
  });

  @override
  State<QuizSwap> createState() => _QuizSwapState();
}

class _QuizSwapState extends State<QuizSwap>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundary = GlobalKey();
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  ui.Image? _picture;
  bool _slides = false;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status.isCompleted) _drop();
    });
    widget.skip?.addListener(_finish);
  }

  @override
  void didUpdateWidget(QuizSwap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.skip != widget.skip) {
      oldWidget.skip?.removeListener(_finish);
      widget.skip?.addListener(_finish);
    }
    if (oldWidget.id == widget.id) return;
    if (!widget.animated) {
      _finish();
      return;
    }
    final reduced = QuizMotion.reduced(context);
    _slides = (widget.slides ?? false) && !reduced;
    final picture = _take();
    _release();
    _picture = picture;
    _controller
      ..duration = reduced ? QuizMotion.fade : widget.duration
      ..forward(from: 0);
  }

  /// The last frame of the old content, or null when it cannot be read:
  /// the new one then comes alone.
  ui.Image? _take() {
    final boundary = _boundary.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary ||
        !boundary.hasSize ||
        boundary.size.isEmpty) {
      return null;
    }
    var ready = true;
    assert(() {
      ready = !boundary.debugNeedsPaint;
      return true;
    }());
    if (!ready) return null;
    return boundary.toImageSync(
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
  }

  void _finish() {
    if (_controller.isAnimating) _controller.value = 1;
  }

  void _drop() {
    if (_picture == null || !mounted) return;
    setState(_release);
  }

  /// The frame that still shows it may not be painted yet.
  void _release() {
    final picture = _picture;
    _picture = null;
    if (picture == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => picture.dispose());
  }

  @override
  void dispose() {
    widget.skip?.removeListener(_finish);
    _controller.dispose();
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = FadeTransition(
      // Each entrance has its own fade when they slide. Otherwise, the old
      // text is gone before the new one: two verses are never mixed.
      opacity: _slides
          ? kAlwaysCompleteAnimation
          : _controller.drive(CurveTween(curve: const Interval(0.4, 1))),
      child: RepaintBoundary(key: _boundary, child: widget.child),
    );
    return CustomPaint(
      painter: _LeavingPainter(
        animation: _controller,
        picture: _picture,
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
        slides: _slides,
      ),
      child: widget.slides == null
          ? content
          : _SwapScope(animation: _controller, slides: _slides, child: content),
    );
  }
}

class _LeavingPainter extends CustomPainter {
  final Animation<double> animation;
  final ui.Image? picture;
  final double pixelRatio;
  final bool slides;

  _LeavingPainter({
    required this.animation,
    required this.picture,
    required this.pixelRatio,
    required this.slides,
  }) : super(repaint: animation);

  static const _sliding = Interval(0, 0.55, curve: QuizMotion.leave);
  static const _fading = Interval(0, 0.45);

  @override
  void paint(Canvas canvas, Size size) {
    final picture = this.picture;
    final gone = (slides ? _sliding : _fading).transform(animation.value);
    if (picture == null || gone >= 1) return;
    final width = picture.width / pixelRatio;
    canvas.drawImageRect(
      picture,
      Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
      Offset(slides ? -0.3 * width * gone : 0, 0) &
          Size(width, picture.height / pixelRatio),
      Paint()
        ..filterQuality = FilterQuality.low
        ..color = Color.fromRGBO(0, 0, 0, 1 - gone),
    );
  }

  @override
  bool shouldRepaint(_LeavingPainter old) =>
      old.picture != picture || old.slides != slides;
}

class _SwapScope extends InheritedWidget {
  final Animation<double> animation;
  final bool slides;

  const _SwapScope({
    required this.animation,
    required this.slides,
    required super.child,
  });

  @override
  bool updateShouldNotify(_SwapScope old) =>
      old.animation != animation || old.slides != slides;
}

/// A part of the new content of a [QuizSwap] that slides: the question
/// first, then each answer in turn.
class QuizEntrance extends StatelessWidget {
  /// 0 comes first.
  final int order;
  final Widget child;

  const QuizEntrance({super.key, required this.order, required this.child});

  static const int _last = 5;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SwapScope>();
    final start = 0.15 + 0.07 * order.clamp(0, _last);
    final entrance = scope == null || !scope.slides
        ? kAlwaysCompleteAnimation
        : scope.animation.drive(
            CurveTween(
              curve: Interval(start, start + 0.5, curve: QuizMotion.enter),
            ),
          );
    return SlideTransition(
      position: entrance.drive(
        Tween(begin: const Offset(0.25, 0), end: Offset.zero),
      ),
      child: FadeTransition(opacity: entrance, child: child),
    );
  }
}
