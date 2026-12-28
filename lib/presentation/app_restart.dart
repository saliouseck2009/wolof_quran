import 'package:flutter/material.dart';

import '../core/config/theme/readable_inks.dart';

/// Above the whole app, to close it and open it again without leaving it:
/// after a restoration, everything the screens hold in memory is outdated.
class AppRestart extends StatefulWidget {
  final Widget child;

  const AppRestart({super.key, required this.child});

  /// Closes the app, runs [whileClosed], then opens it at its home page.
  /// Completes once the new home page is there, even if [whileClosed]
  /// failed: its error is then thrown again.
  static Future<void> run(
    BuildContext context,
    Future<void> Function() whileClosed,
  ) => context.findAncestorStateOfType<_AppRestartState>()!._run(
    whileClosed,
    Theme.of(context).colorScheme,
  );

  @override
  State<AppRestart> createState() => _AppRestartState();
}

class _AppRestartState extends State<AppRestart> {
  int _opening = 0;

  /// Colors of the waiting page; null while the app is open.
  ColorScheme? _closed;

  Future<void> _run(
    Future<void> Function() whileClosed,
    ColorScheme colors,
  ) async {
    if (_closed != null) return;
    setState(() => _closed = colors);
    // The screens are gone, and what they saved on leaving is on its way to
    // the database, before what follows.
    await WidgetsBinding.instance.endOfFrame;
    try {
      await whileClosed();
    } finally {
      setState(() {
        _opening++;
        _closed = null;
      });
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  @override
  Widget build(BuildContext context) {
    final closed = _closed;
    if (closed == null) {
      return KeyedSubtree(key: ValueKey(_opening), child: widget.child);
    }
    return ColoredBox(
      color: closed.surface,
      child: Center(
        child: CircularProgressIndicator(
          color: closed.primaryInk,
          backgroundColor: closed.primaryInk.withValues(alpha: 0.15),
        ),
      ),
    );
  }
}
