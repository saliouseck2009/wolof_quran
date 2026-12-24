import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../l10n/generated/app_localizations.dart';
import '../cubits/reminder_home_cubit.dart';
import '../utils/home_card_colors.dart';
import '../../core/config/theme/seasonal_theme.dart';
import 'daily_inspiration_card.dart';
import 'home_today_card.dart';

/// « Ton rappel du jour » and the title of the reminder: the compact entry
/// that takes the place of the verse of the day card. It never opens
/// anything by itself.
class ReminderHomeEntry extends StatelessWidget {
  final VoidCallback onOpen;
  const ReminderHomeEntry({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ReminderHomeCubit, ReminderHomeState>(
        builder: (context, state) {
          if (state is! ReminderHomeLoaded) return const SizedBox.shrink();
          final colors = Theme.of(context).colorScheme;
          return HomeTodayCard(
            icon: Icons.format_quote_rounded,
            iconRadius: BorderRadius.circular(HomeTodayCard.iconBoxSize / 2),
            iconBackground: homeAccentColor(colors).withValues(alpha: 0.12),
            background: homeCardColor(colors),
            overline: AppLocalizations.of(context)!.dailyReminderTitle,
            title: state.card.title,
            onTap: onOpen,
          );
        },
      );
}

/// The reading of « Aujourd'hui »: the reminder entry when there is one, the
/// verse of the day card otherwise. During Ramadan the verse of the day of
/// the month stays on top and the entry comes right under it (Q4).
class ReminderOrDailyCard extends StatelessWidget {
  const ReminderOrDailyCard({super.key, this.dailyCard, this.ramadan});

  /// The verse of the day card; tests give a placeholder.
  final Widget? dailyCard;

  /// Forces the Ramadan layout; null reads the seasonal theme.
  final bool? ramadan;

  @override
  Widget build(BuildContext context) {
    final daily = dailyCard ?? const DailyInspirationCard();
    return BlocBuilder<ReminderHomeCubit, ReminderHomeState>(
      builder: (context, state) {
        // A short wait rather than the verse of the day flashing before
        // the reminder replaces it.
        if (state is ReminderHomeLoading) return const SizedBox.shrink();
        if (state is! ReminderHomeLoaded) return daily;
        final entry = ReminderHomeEntry(
          onOpen: () => Navigator.of(context).pushNamed('/reminder-feed'),
        );
        final isRamadan =
            ramadan ?? SeasonalTheme.of(context) == SeasonalTheme.ramadan;
        if (!isRamadan) return entry;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [daily, const SizedBox(height: 10), entry],
        );
      },
    );
  }
}
