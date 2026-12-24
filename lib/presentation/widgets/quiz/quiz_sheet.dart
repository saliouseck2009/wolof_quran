import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';

/// Opens a quiz bottom sheet (FunQVerset, FunQuitManche): white, rounded
/// top, a handle, scrollable when the text is large.
Future<T?> showQuizSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    // Above the routes: it does not get their reading direction.
    builder: (context) => Directionality(
      textDirection: TextDirection.ltr,
      child: QuizSheet(child: builder(context)),
    ),
  );
}

class QuizSheet extends StatelessWidget {
  final Widget child;

  const QuizSheet({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: c.track,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
