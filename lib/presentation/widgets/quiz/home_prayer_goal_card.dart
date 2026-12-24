import 'dart:developer';

import 'package:flutter/material.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../domain/usecases/quiz/prayer_goal_usecases.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';
import '../../utils/home_card_colors.dart';
import '../../views/quiz/prayer_goal_page.dart';
import '../../views/quiz/quiz_entry_page.dart';
import '../../views/quiz/quiz_loading.dart';
import '../home_today_card.dart';

/// « Comprendre ma prière » on the app home, during Ramadan. Hidden while
/// the goal is closed, and once it is reached.
///
/// Its texts are those of the app: the home shows it before the content of
/// the quiz is there.
class HomePrayerGoalCard extends StatefulWidget {
  const HomePrayerGoalCard({super.key});

  @override
  State<HomePrayerGoalCard> createState() => _HomePrayerGoalCardState();
}

class _HomePrayerGoalCardState extends State<HomePrayerGoalCard>
    with ReloadOnReturn {
  int? _earned;

  @override
  void initState() {
    super.initState();
    onReturn();
  }

  @override
  Future<void> onReturn() async {
    try {
      final earned = await locator<CountPrayerSurahsUseCase>()();
      if (mounted) setState(() => _earned = earned);
    } catch (e) {
      // The home must open whatever happens to the quiz.
      log('HomePrayerGoalCard: not loaded — $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final earned = _earned;
    final total = PrayerGoal.surahs.length;
    if (earned == null || earned == total) return const SizedBox.shrink();
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HomeTodayCard(
        icon: prayerGoalIcon,
        iconRadius: BorderRadius.circular(13),
        iconBackground: homeGoldTint(colorScheme),
        background: homeCardColor(colorScheme),
        title: localizations.prayerGoalTitle,
        subtitle: earned == 0
            ? localizations.prayerGoalStart
            : localizations.prayerGoalProgress(earned, total),
        onTap: () => Navigator.pushNamed(
          context,
          QuizEntryPage.routeName,
          arguments: const QuizEntryArguments(
            openAfter: PrayerGoalPage.routeName,
          ),
        ),
      ),
    );
  }
}
