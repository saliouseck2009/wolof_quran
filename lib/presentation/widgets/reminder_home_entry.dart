import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../l10n/generated/app_localizations.dart';
import '../cubits/reminder_home_cubit.dart';
import '../utils/home_card_colors.dart';
import '../../core/config/theme/seasonal_theme.dart';
import '../views/reminders/reminder_texts.dart';
import 'daily_inspiration_card.dart';

/// « Ton rappel du jour · Espérance · Al-Inshirah 94:5-6 · Ouvrir »: the
/// compact entry that takes the place of the verse of the day card. It
/// never opens anything by itself.
class ReminderHomeEntry extends StatelessWidget {
  final VoidCallback onOpen;
  const ReminderHomeEntry({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ReminderHomeCubit, ReminderHomeState>(
        builder: (context, state) {
          if (state is! ReminderHomeLoaded) return const SizedBox.shrink();
          final card = state.card;
          final l = AppLocalizations.of(context)!;
          final locale = Localizations.localeOf(context).languageCode;
          final colors = Theme.of(context).colorScheme;
          return Material(
            color: homeCardColor(colors),
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: homeAccentColor(colors).withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.auto_awesome,
                        size: 20,
                        color: homeGoldInk(colors),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.dailyReminderTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: homeGoldInk(colors),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            card.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${reminderThemeLabel(l, card.theme)} · '
                            '${reminderReference(card, locale)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: homeAccentInk(colors),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l.dailyReminderOpen,
                      style: TextStyle(
                        color: homeAccentInk(colors),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
}

/// The top card of the home: the reminder entry when there is one, the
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
          children: [daily, const SizedBox(height: 16), entry],
        );
      },
    );
  }
}
