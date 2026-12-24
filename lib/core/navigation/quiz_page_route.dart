import 'package:flutter/material.dart';

import '../quiz/quiz_colors.dart';
import '../quiz/quiz_motion.dart';

/// A page of the quiz.
///
/// Opened from [QuizPageRoute.openFrom], what was touched (a tile, a medal,
/// the square of a surah) opens until it is the page, and closes on the way
/// back. A result ([fades]) takes the place of its game. The other pages
/// keep the transition of the phone.
///
/// The page is only uncovered, never scaled nor moved: it may show a verse.
class QuizPageRoute<T> extends MaterialPageRoute<T> {
  QuizPageRoute({required super.builder, super.settings, this.fades = false})
    : _origin = fades ? null : _touched;

  final bool fades;
  final Rect? _origin;

  static Rect? _touched;

  /// Runs [open], the `onTap` of the widget of [context]: a quiz page that
  /// it opens right away grows from this widget.
  static void openFrom(BuildContext context, VoidCallback open) {
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      _touched = box.localToGlobal(Offset.zero) & box.size;
    }
    try {
      open();
    } finally {
      _touched = null;
    }
  }

  bool get _own => fades || _origin != null;

  @override
  Duration get transitionDuration =>
      _own ? QuizMotion.page : super.transitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      _own ? QuizMotion.pageBack : super.reverseTransitionDuration;

  /// « Réduire les animations » makes it a fade, not a sudden change: the
  /// time of the animation stays.
  @override
  AnimationController createAnimationController() => _own
      ? AnimationController(
          vsync: navigator!,
          duration: transitionDuration,
          reverseDuration: reverseTransitionDuration,
          debugLabel: debugLabel,
          animationBehavior: AnimationBehavior.preserve,
        )
      : super.createAnimationController();

  /// The page under it does not move aside: it is what is being opened.
  @override
  bool canTransitionFrom(TransitionRoute<dynamic> previousRoute) =>
      !_own && super.canTransitionFrom(previousRoute);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!_own) {
      return super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    // The back gesture of the phone keeps its own transition.
    final gesture = popGestureInProgress;
    return _Opening(
      animation: gesture ? kAlwaysCompleteAnimation : animation,
      origin: QuizMotion.reduced(context) ? null : _origin,
      child: super.buildTransitions(
        context,
        gesture ? animation : kAlwaysCompleteAnimation,
        secondaryAnimation,
        child,
      ),
    );
  }
}

class _Opening extends StatelessWidget {
  const _Opening({
    required this.animation,
    required this.origin,
    required this.child,
  });

  final Animation<double> animation;

  /// Null: a fade alone.
  final Rect? origin;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      // The page under it is gone before this one comes: two texts are
      // never read one through the other.
      if (origin == null)
        IgnorePointer(
          child: FadeTransition(
            opacity: _part(0, QuizMotion.pageGone),
            child: ColoredBox(color: QuizColors.of(context).background),
          ),
        ),
      FadeTransition(
        opacity: origin == null
            ? _part(QuizMotion.pageGone, 1)
            : _part(0, 0.35),
        child: ClipRRect(
          clipper: origin == null ? null : _OpeningClipper(animation, origin!),
          // Built again at each step of [animation]: no clip left once open.
          clipBehavior: origin == null || animation.value == 1
              ? Clip.none
              : Clip.antiAlias,
          child: child,
        ),
      ),
    ],
  );

  Animation<double> _part(double from, double to) =>
      animation.drive(CurveTween(curve: Interval(from, to)));
}

class _OpeningClipper extends CustomClipper<RRect> {
  _OpeningClipper(this.animation, this.origin) : super(reclip: animation);

  final Animation<double> animation;
  final Rect origin;

  @override
  RRect getClip(Size size) {
    final t = Curves.easeInOutCubic.transform(animation.value);
    return RRect.fromRectAndRadius(
      Rect.lerp(origin, Offset.zero & size, t)!,
      Radius.circular(20 * (1 - t)),
    );
  }

  @override
  bool shouldReclip(_OpeningClipper old) =>
      old.animation != animation || old.origin != origin;
}
