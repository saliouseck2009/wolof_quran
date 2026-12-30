import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../core/quiz/quiz_motion.dart';

/// Turns the cards of a pile when [index] changes, as with memory cards: the
/// one on top goes away to the side and shows the next; going back, it comes
/// again over the others. With « Réduire les animations », one fades into the
/// other.
///
/// The card that is no longer there is a picture: nothing is on screen twice,
/// for a screen reader or for a finger.
class CardTurn extends StatefulWidget {
  const CardTurn({
    super.key,
    required this.index,
    required this.inset,
    required this.rise,
    required this.top,
    required this.radius,
    required this.child,
  });

  final int index;

  /// How much narrower on each side, and higher, the next card of the pile is.
  final double inset;
  final double rise;

  /// Where the card starts in [child], and its corners: for its shadow.
  final double top;
  final double radius;

  final Widget child;

  @override
  State<CardTurn> createState() => _CardTurnState();
}

class _CardTurnState extends State<CardTurn>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundary = GlobalKey();
  late final AnimationController _controller =
      AnimationController(
        vsync: this,
        value: 1,
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status.isCompleted && _picture != null && mounted) {
          setState(_release);
        }
      });
  ui.Image? _picture;
  bool _isBack = false;
  bool _isReduced = false;

  @override
  void didUpdateWidget(CardTurn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    final picture = _take();
    _release();
    _picture = picture;
    _isBack = widget.index < oldWidget.index;
    _isReduced = QuizMotion.reduced(context);
    _controller
      ..duration = _isReduced ? QuizMotion.fade : QuizMotion.card
      ..forward(from: 0);
  }

  /// The last frame of the card, or null when it cannot be read: the other
  /// one then comes alone.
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

  /// The frame that still shows it may not be painted yet.
  void _release() {
    final picture = _picture;
    _picture = null;
    if (picture == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => picture.dispose());
  }

  @override
  void dispose() {
    _controller.dispose();
    _release();
    super.dispose();
  }

  /// The card on top, [away] from the pile: 0 on it, 1 gone.
  static Matrix4 _onTop(Size size, double away, bool isRtl) {
    final side = isRtl ? 1.0 : -1.0;
    // Turns around a point under it, as in a hand.
    return Matrix4.translationValues(
        side * away * (size.width + 60) + size.width / 2,
        size.height,
        0,
      )
      ..rotateZ(side * away * 0.14)
      ..translateByDouble(-size.width / 2, -size.height, 0, 1);
  }

  /// The card under it, [out] of the pile: 0 still in it, 1 on top.
  Matrix4 _under(Size size, double out) {
    final scale = 1 - 2 * widget.inset / math.max(size.width, 1) * (1 - out);
    return Matrix4.translationValues(
        size.width / 2,
        widget.top - widget.rise * (1 - out),
        0,
      )
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-size.width / 2, -widget.top, 0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final picture = _picture;
    final painter = picture == null
        ? null
        : _PicturePainter(
            animation: _controller,
            picture: picture,
            pixelRatio: MediaQuery.devicePixelRatioOf(context),
            transformOf: (size, t) => _isReduced
                ? Matrix4.identity()
                : _isBack
                ? _under(size, 1 - QuizMotion.enter.transform(t))
                : _onTop(size, _leave.transform(t), isRtl),
            // Seen until it is out, or covered.
            fade: _isReduced ? const Interval(0, 1) : const Interval(0.7, 1),
            shadow: _isReduced || _isBack
                ? null
                : (top: widget.top, radius: widget.radius),
          );
    return LayoutBuilder(
      builder: (context, constraints) => CustomPaint(
        painter: _isBack ? painter : null,
        foregroundPainter: _isBack ? null : painter,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            final size = constraints.biggest;
            return Opacity(
              opacity: _isReduced ? t : 1,
              child: Transform(
                transform: _isReduced || t == 1
                    ? Matrix4.identity()
                    : _isBack
                    ? _onTop(size, 1 - QuizMotion.enter.transform(t), isRtl)
                    : _under(size, QuizMotion.enter.transform(t)),
                child: child,
              ),
            );
          },
          child: RepaintBoundary(key: _boundary, child: widget.child),
        ),
      ),
    );
  }

  static const Curve _leave = Curves.easeInOutCubic;
}

class _PicturePainter extends CustomPainter {
  _PicturePainter({
    required this.animation,
    required this.picture,
    required this.pixelRatio,
    required this.transformOf,
    required this.fade,
    required this.shadow,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final ui.Image picture;
  final double pixelRatio;
  final Matrix4 Function(Size size, double t) transformOf;
  final Interval fade;
  final ({double top, double radius})? shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final seen = 1 - fade.transform(animation.value);
    if (seen <= 0) return;
    canvas
      ..save()
      ..transform(transformOf(size, animation.value).storage);
    if (shadow case (:final top, :final radius)) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(0, top, size.width, size.height),
          Radius.circular(radius),
        ).shift(const Offset(0, 4)),
        Paint()
          ..color = const Color(0xFF4A3A10).withValues(alpha: 0.2 * seen)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
    canvas
      ..drawImageRect(
        picture,
        Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
        Offset.zero &
            Size(picture.width / pixelRatio, picture.height / pixelRatio),
        Paint()
          ..filterQuality = FilterQuality.low
          ..color = Color.fromRGBO(0, 0, 0, seen),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_PicturePainter old) => true;
}
