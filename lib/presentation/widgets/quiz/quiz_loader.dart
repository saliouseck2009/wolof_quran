import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';

/// The spinner of the quiz pages, in the green of the quiz whatever the
/// season of the app.
class QuizLoader extends StatelessWidget {
  const QuizLoader({super.key});

  @override
  Widget build(BuildContext context) {
    final green = QuizColors.of(context).green;
    return CircularProgressIndicator(
      color: green,
      backgroundColor: green.withValues(alpha: 0.15),
    );
  }
}
