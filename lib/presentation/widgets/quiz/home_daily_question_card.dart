import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../domain/usecases/quiz/daily_question_usecases.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/quiz/daily_question_status_cubit.dart';
import '../../utils/home_card_colors.dart';
import '../../views/quiz/daily_question_page.dart';
import '../../views/quiz/quiz_entry_page.dart';
import '../home_today_card.dart';

/// The question of the day on the app home. It goes through the door of the
/// quiz, which installs the content when needed, then opens the question.
///
/// Like the quiz tile of the menu, its texts are those of the app: the home
/// shows it before the `textes` pack is there.
class HomeDailyQuestionCard extends StatelessWidget {
  const HomeDailyQuestionCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DailyQuestionStatusCubit, DailyQuestionStatus?>(
      builder: (context, status) {
        if (status == null || status == DailyQuestionStatus.unavailable) {
          return const SizedBox.shrink();
        }
        final localizations = AppLocalizations.of(context)!;
        final colorScheme = Theme.of(context).colorScheme;
        final isDark = colorScheme.brightness == Brightness.dark;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: HomeTodayCard(
            icon: Icons.quiz_outlined,
            iconRadius: BorderRadius.circular(13),
            iconBackground: isDark
                ? colorScheme.secondary.withValues(alpha: 0.1)
                : homeCardColor(colorScheme),
            background: homeGoldTint(colorScheme),
            title: localizations.dailyQuestionTitle,
            subtitle: status == DailyQuestionStatus.done
                ? localizations.dailyQuestionDone
                : localizations.dailyQuestionWaiting,
            onTap: () => Navigator.pushNamed(
              context,
              QuizEntryPage.routeName,
              arguments: const QuizEntryArguments(
                openAfter: DailyQuestionPage.routeName,
              ),
            ),
          ),
        );
      },
    );
  }
}
