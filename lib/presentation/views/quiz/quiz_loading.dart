import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../widgets/quiz/quiz_text_styles.dart';

/// Loads [future] and builds the page with its value; a spinner while
/// loading, the error (debug text of the prototype) when it fails.
class QuizLoading<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T value, VoidCallback reload)
  builder;

  const QuizLoading({super.key, required this.load, required this.builder});

  @override
  State<QuizLoading<T>> createState() => _QuizLoadingState<T>();
}

class _QuizLoadingState<T> extends State<QuizLoading<T>> {
  late Future<T> _future = widget.load();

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
                      style: QuizTextStyles.poppins(size: 13, color: c.error),
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        );
      },
    );
  }
}
