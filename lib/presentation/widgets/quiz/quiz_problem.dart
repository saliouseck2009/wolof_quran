import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_content_unavailable.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../views/quiz/quiz_entry_page.dart';
import 'quiz_buttons.dart';
import 'quiz_emblem.dart';
import 'quiz_layout.dart';
import 'quiz_text_styles.dart';

/// Said in place of a quiz page that could not open, and never the technical
/// text of [error]. The texts of the quiz may be what is missing: these come
/// from the app.
class QuizProblem extends StatelessWidget {
  final Object? error;

  /// « Réessayer ». When the content itself is missing, the button goes to
  /// the door of the quiz, which downloads it.
  final VoidCallback onRetry;

  const QuizProblem({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    if (localizations == null) return const SizedBox.shrink();
    return SingleChildScrollView(
      child: QuizColumn(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: QuizEmblem(icon: Icons.refresh_rounded, size: 88),
            ),
            const SizedBox(height: 18),
            Text(
              localizations.quizProblem,
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(
                size: 15,
                color: QuizColors.of(context).ink,
              ),
            ),
            const SizedBox(height: 24),
            QuizPrimaryButton(
              label: localizations.retry,
              onPressed: error is QuizContentUnavailable
                  ? () => Navigator.of(
                      context,
                    ).pushReplacementNamed(QuizEntryPage.routeName)
                  : onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

/// The same words on a page that stays usable: a game that did not start, an
/// answer that was not saved.
class QuizProblemLine extends StatelessWidget {
  /// [QuizColors.danger] by default.
  final Color? color;

  const QuizProblemLine({super.key, this.color});

  @override
  Widget build(BuildContext context) => Text(
    AppLocalizations.of(context)?.quizProblem ?? '',
    textAlign: TextAlign.center,
    style: QuizTextStyles.poppins(
      size: 13,
      color: color ?? QuizColors.of(context).danger,
    ),
  );
}
