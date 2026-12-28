import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/layout/content_constraint.dart';
import '../../../core/utils/constants/constants.dart';
import '../../../domain/entities/audio_mode.dart';
import '../../../domain/entities/reciter.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/audio_availability_cubit.dart';
import 'reciter_list_header.dart';
import 'reciter_list_item.dart';

class ReciterListView extends StatelessWidget {
  const ReciterListView({
    super.key,
    required this.reciters,
    required this.selectedReciter,
    required this.onSelectReciter,
    required this.onOpenChapters,
    required this.onOpenUpdates,
    this.modeOf,
    this.onModeChanged,
  });

  final List<Reciter> reciters;
  final Reciter? selectedReciter;
  final ValueChanged<Reciter> onSelectReciter;
  final ValueChanged<Reciter> onOpenChapters;
  final ValueChanged<Reciter> onOpenUpdates;
  final AudioMode Function(String reciterId)? modeOf;
  final void Function(Reciter reciter, AudioMode mode)? onModeChanged;

  static bool _isImam(Reciter reciter) =>
      reciter.id == imamSarrId || reciter.id == wolofArchiveId;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final imam = [
      for (final reciter in reciters)
        if (_isImam(reciter)) reciter,
    ];
    final others = [
      for (final reciter in reciters)
        if (!_isImam(reciter)) reciter,
    ];

    return BlocBuilder<AudioAvailabilityCubit, AudioAvailabilityState>(
      builder: (context, availabilityState) {
        Widget item(Reciter reciter) {
          final onModeChanged = this.onModeChanged;
          return ReciterListItem(
            reciter: reciter,
            isSelected: selectedReciter?.id == reciter.id,
            unreadNewCount: availabilityState.unreadCountForReciter(reciter.id),
            onSelect: reciter.isAvailable
                ? () => onSelectReciter(reciter)
                : null,
            onOpenChapters: () => onOpenChapters(reciter),
            onOpenUpdates: () => onOpenUpdates(reciter),
            mode: modeOf?.call(reciter.id) ?? reciter.modes.first,
            onModeChanged: onModeChanged == null
                ? null
                : (mode) => onModeChanged(reciter, mode),
          );
        }

        return CustomScrollView(
          slivers: [
            const SliverContentConstraint(
              maxWidth: ContentWidths.reading,
              sliver: SliverToBoxAdapter(child: ReciterListHeader()),
            ),
            SliverContentConstraint(
              maxWidth: ContentWidths.reading,
              sliver: SliverList.list(
                children: [
                  for (final reciter in imam) item(reciter),
                  if (others.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
                      child: Text(
                        localizations.recitersSection,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    for (final reciter in others) item(reciter),
                    if (others.any((other) => isFoundationVoice(other.id)))
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                        child: Text(
                          Constants.quranFoundationCredit,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
