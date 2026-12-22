import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// For the pages whose coloured header goes up to the top of the screen and
/// scrolls with their content: once scrolled, a band of [color] keeps the
/// clock readable. At rest, the header is left as it is.
class QuizStatusBar extends StatefulWidget {
  final Color color;
  final Widget child;

  const QuizStatusBar({super.key, required this.color, required this.child});

  @override
  State<QuizStatusBar> createState() => _QuizStatusBarState();
}

class _QuizStatusBarState extends State<QuizStatusBar> {
  bool _scrolled = false;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      final scrolled = notification.metrics.pixels > 0;
      if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Stack(
      children: [
        Positioned.fill(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: widget.child,
          ),
        ),
        if (_scrolled)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top,
            child: ColoredBox(
              key: const ValueKey('quiz-status-band'),
              color: widget.color,
            ),
          ),
      ],
    ),
  );
}
