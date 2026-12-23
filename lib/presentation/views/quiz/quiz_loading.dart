import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../widgets/quiz/quiz_text_styles.dart';

/// Calls [onReturn] each time the page is back on screen. Awaiting
/// `pushNamed` is not enough: it ends as soon as the page opened is replaced
/// (a game by its result, then by the next game).
mixin ReloadOnReturn<W extends StatefulWidget> on State<W> {
  bool _wasCurrent = true;

  void onReturn();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (current && !_wasCurrent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) onReturn();
      });
    }
    _wasCurrent = current;
  }
}

/// Loads [future] and builds the page with its value; a spinner while
/// loading, the error (debug text of the prototype) when it fails.
class QuizLoading<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T value, VoidCallback reload)
  builder;

  /// Loads again when the page is back on screen, or the app back in front
  /// (the day may have changed): for the pages that show a progress, not for
  /// the games.
  final bool reloadOnReturn;

  const QuizLoading({
    super.key,
    required this.load,
    required this.builder,
    this.reloadOnReturn = false,
  });

  @override
  State<QuizLoading<T>> createState() => _QuizLoadingState<T>();
}

class _QuizLoadingState<T> extends State<QuizLoading<T>> with ReloadOnReturn {
  late Future<T> _future = widget.load();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// A page under another one waits for [onReturn].
  void _onResume() {
    if (ModalRoute.isCurrentOf(context) ?? true) onReturn();
  }

  @override
  void onReturn() {
    if (widget.reloadOnReturn) _reload();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = widget.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return widget.builder(context, snapshot.requireData, _reload);
        }
        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(backgroundColor: c.background),
          body: Center(
            child: snapshot.hasError
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      '${snapshot.error}',
                      style: QuizTextStyles.poppins(size: 13, color: c.danger),
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
