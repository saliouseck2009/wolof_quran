import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../core/layout/content_constraint.dart';
import '../../../domain/entities/reciter.dart';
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
    this.wolofOnlyReciters = const {},
    this.onWolofOnlyChanged,
  });

  final List<Reciter> reciters;
  final Reciter? selectedReciter;
  final ValueChanged<Reciter> onSelectReciter;
  final ValueChanged<Reciter> onOpenChapters;
  final ValueChanged<Reciter> onOpenUpdates;
  final Set<String> wolofOnlyReciters;
  final void Function(Reciter reciter, bool wolofOnly)? onWolofOnlyChanged;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AudioAvailabilityCubit, AudioAvailabilityState>(
      builder: (context, availabilityState) {
        return CustomScrollView(
          slivers: [
            const SliverContentConstraint(
              maxWidth: ContentWidths.reading,
              sliver: SliverToBoxAdapter(child: ReciterListHeader()),
            ),
            SliverContentConstraint(
              maxWidth: ContentWidths.reading,
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final reciter = reciters[index];
                  final isSelected = selectedReciter?.id == reciter.id;
                  final onWolofOnlyChanged = this.onWolofOnlyChanged;
                  final unreadCount = availabilityState.unreadCountForReciter(
                    reciter.id,
                  );

                  return ReciterListItem(
                    reciter: reciter,
                    isSelected: isSelected,
                    unreadNewCount: unreadCount,
                    onSelect: () => onSelectReciter(reciter),
                    onOpenChapters: () => onOpenChapters(reciter),
                    onOpenUpdates: () => onOpenUpdates(reciter),
                    isWolofOnly: wolofOnlyReciters.contains(reciter.id),
                    onWolofOnlyChanged: onWolofOnlyChanged == null
                        ? null
                        : (value) => onWolofOnlyChanged(reciter, value),
                  );
                }, childCount: reciters.length),
              ),
            ),
          ],
        );
      },
    );
  }
}
