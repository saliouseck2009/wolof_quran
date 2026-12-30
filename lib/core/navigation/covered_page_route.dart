import 'package:flutter/material.dart';

/// A page opened together with the one that covers it: it is only there for
/// the way back. It stays hidden while both arrive, or it would show for a
/// moment beside the page on top. Once on top itself, it moves like any other:
/// hidden during a back gesture, it would keep every touch for itself.
class CoveredPageRoute<T> extends MaterialPageRoute<T> {
  CoveredPageRoute({required super.builder, super.settings});

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => animation.status == AnimationStatus.forward && !isCurrent
      ? Offstage(child: child)
      : super.buildTransitions(context, animation, secondaryAnimation, child);
}
