import 'package:flutter/material.dart';

/// The colour of the strip that Android keeps under the pages for its
/// navigation bar, while something of another colour touches it.
final ValueNotifier<Color?> bottomEdgeColor = ValueNotifier(null);

/// Carries [color] on under [child], down to the edge of the screen, as long
/// as nothing covers the page it is on.
class BottomEdge extends StatefulWidget {
  const BottomEdge({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  State<BottomEdge> createState() => _BottomEdgeState();
}

class _BottomEdgeState extends State<BottomEdge> {
  /// Those on screen, the last one on top.
  static final List<_BottomEdgeState> _shown = [];

  void _update(bool isShown) {
    _shown.remove(this);
    if (isShown) _shown.add(this);
    // The page itself is being built.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => bottomEdgeColor.value = _shown.lastOrNull?.widget.color,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update(ModalRoute.isCurrentOf(context) ?? true);
  }

  @override
  void didUpdateWidget(BottomEdge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color && _shown.contains(this)) {
      _update(true);
    }
  }

  @override
  void dispose() {
    _update(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
