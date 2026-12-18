import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../l10n/generated/app_localizations.dart';
import '../cubits/reminder_home_cubit.dart';
import '../utils/home_card_colors.dart';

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
          final colors = Theme.of(context).colorScheme;
          return Material(
            color: homeCardColor(colors),
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.dailyReminderTitle,
                            style: TextStyle(
                              color: homeGoldInk(colors),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            card.theme,
                            style: TextStyle(
                              color: homeAccentInk(colors),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            card.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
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
