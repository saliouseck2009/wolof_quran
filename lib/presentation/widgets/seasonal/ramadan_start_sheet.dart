import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/reading/local_date.dart';
import '../../../core/seasonal/ramadan_calendar.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/seasonal_theme_cubit.dart';
import '../../utils/home_card_colors.dart';
import '../settings/settings_sheet.dart';

/// Lets the user say on which day their community started to fast: the
/// earliest start of the config, or up to [RamadanCalendar.maxStartOffset]
/// days later. The days are tiles; a preview shows what today becomes with
/// the tile chosen, and nothing changes until the user confirms. Does
/// nothing out of a dated Ramadan.
Future<void> showRamadanStartSheet(BuildContext context) async {
  final cubit = context.read<SeasonalThemeCubit>();
  if (cubit.state.earliestFirstDay == null) {
    return;
  }
  final localizations = AppLocalizations.of(context)!;
  await showSettingsSheet<void>(
    context: context,
    title: localizations.ramadanStartTitle,
    subtitle: localizations.ramadanStartSubtitle,
    builder: (sheetContext) =>
        BlocProvider.value(value: cubit, child: const _StartChoices()),
  );
}

class _StartChoices extends StatefulWidget {
  const _StartChoices();

  @override
  State<_StartChoices> createState() => _StartChoicesState();
}

class _StartChoicesState extends State<_StartChoices> {
  late int _offset = context.read<SeasonalThemeCubit>().state.startOffset;

  Future<void> _confirm() async {
    await context.read<SeasonalThemeCubit>().setStartOffset(_offset);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SeasonalThemeCubit>();
    final state = cubit.state;
    final earliest = state.earliestFirstDay;
    final calendar = state.calendar;
    if (earliest == null || calendar == null) {
      return const SizedBox.shrink();
    }
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final now = cubit.now();
    final preview = calendar
        .shiftedBy(_offset - state.startOffset)
        .momentAt(now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          explicitChildNodes: true,
          child: Row(
            children: [
              for (
                var offset = 0;
                offset <= RamadanCalendar.maxStartOffset;
                offset++
              ) ...[
                if (offset > 0) const SizedBox(width: 8),
                Expanded(
                  child: _DayTile(
                    day: earliest.addDays(offset),
                    selected: _offset == offset,
                    onTap: () => setState(() => _offset = offset),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Preview(
          today: LocalDate.fromDateTime(now),
          status: _statusOf(localizations, preview),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            localizations.ramadanStartNote,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _confirm,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Text(localizations.confirm),
        ),
      ],
    );
  }

  /// What the banner would say today with the start chosen.
  static String _statusOf(AppLocalizations l, RamadanMoment? moment) {
    if (moment == null) {
      return l.ramadanStartOutside;
    }
    final night = moment.night;
    final day = moment.day;
    if (night != null) {
      return l.ramadanNight(night);
    }
    if (day != null) {
      return l.ramadanDay(day);
    }
    return switch (moment.period) {
      RamadanPeriod.eve => l.ramadanStartsTonight,
      RamadanPeriod.eid => l.eidGreeting,
      _ => l.ramadanGreeting,
    };
  }
}

/// One possible first day: weekday, day number and month, stacked.
class _DayTile extends StatelessWidget {
  final LocalDate day;
  final bool selected;
  final VoidCallback onTap;

  const _DayTile({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final date = day.toDateTime();
    final colorScheme = Theme.of(context).colorScheme;
    final foreground = selected ? colorScheme.onPrimary : colorScheme.onSurface;
    final muted = selected
        ? colorScheme.onPrimary.withValues(alpha: 0.8)
        : colorScheme.onSurface.withValues(alpha: 0.65);

    return Semantics(
      label: MaterialLocalizations.of(context).formatFullDate(date),
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      excludeSemantics: true,
      child: Material(
        color: selected ? colorScheme.primary : homeCardColor(colorScheme),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: selected
              ? BorderSide.none
              : BorderSide(
                  color: colorScheme.onSurface.withValues(alpha: 0.14),
                ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 92,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat.E(locale).format(date),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: muted,
                  ),
                ),
                Text(
                  DateFormat.d(locale).format(date),
                  style: TextStyle(
                    fontSize: 26,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: foreground,
                  ),
                ),
                Text(
                  DateFormat.MMM(locale).format(date),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: selected ? colorScheme.secondaryContainer : muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Today's date and what it becomes with the start chosen.
class _Preview extends StatelessWidget {
  final LocalDate today;
  final String status;

  const _Preview({required this.today, required this.status});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final colorScheme = Theme.of(context).colorScheme;
    final accent = colorScheme.brightness == Brightness.dark
        ? colorScheme.tertiary
        : colorScheme.primary;

    return SettingsSheetCard(
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.calendar_today_outlined,
                size: 20,
                color: accent,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localizations.ramadanStartToday(
                      DateFormat.MMMMEEEEd(locale).format(today.toDateTime()),
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
