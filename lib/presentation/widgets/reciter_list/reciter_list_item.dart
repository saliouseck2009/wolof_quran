import 'package:flutter/material.dart';

import '../../../domain/entities/audio_mode.dart';
import '../../../domain/entities/reciter.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../utils/audio_mode_label.dart';

class ReciterListItem extends StatelessWidget {
  const ReciterListItem({
    super.key,
    required this.reciter,
    required this.isSelected,
    required this.unreadNewCount,
    required this.onSelect,
    required this.onOpenChapters,
    required this.onOpenUpdates,
    this.mode = AudioMode.arabicAndWolof,
    this.onModeChanged,
  });

  final Reciter reciter;
  final bool isSelected;
  final int unreadNewCount;

  /// Null for a reciter who is no longer offered.
  final VoidCallback? onSelect;
  final VoidCallback onOpenChapters;
  final VoidCallback onOpenUpdates;

  /// What is heard of this reciter.
  final AudioMode mode;

  /// Without it, or for a reciter heard in one way only, no choice.
  final ValueChanged<AudioMode>? onModeChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final localizations = AppLocalizations.of(context)!;
    final accentGreen = colorScheme.primary;
    final isDark = colorScheme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? colorScheme.surfaceContainer : colorScheme.onPrimary,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isDark
              ? [
                  BoxShadow(
                    color: colorScheme.primary.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: onOpenChapters,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.person,
                          color: isDark ? colorScheme.onPrimary : accentGreen,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reciter.name,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurface,
                                  ),
                            ),
                            if (reciter.arabicName.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                reciter.arabicName,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                            if (reciter.id == wolofArchiveId) ...[
                              const SizedBox(height: 4),
                              Text(
                                localizations.wolofOnlyDescription,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? accentGreen.withValues(alpha: 0.15)
                                        : colorScheme.onSurfaceVariant
                                              .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    // The check mark already tells who
                                    // is chosen.
                                    reciter.isClosed || !reciter.isAvailable
                                        ? localizations.reciterWithdrawn
                                        : isSelected
                                        ? localizations.defaultReciter
                                        : localizations.available,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w500,
                                          color: isDark
                                              ? colorScheme.onPrimary
                                              : accentGreen,
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (unreadNewCount > 0)
                                  InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: onOpenUpdates,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colorScheme.primary,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        localizations.newAudioBadge(
                                          unreadNewCount,
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: colorScheme.onPrimary,
                                            ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (onSelect != null)
                        GestureDetector(
                          onTap: onSelect,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: colorScheme.surface,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              isSelected
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: isDark
                                  ? colorScheme.onPrimary
                                  : accentGreen,
                              size: 20,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (isSelected &&
                  onModeChanged != null &&
                  reciter.modes.length > 1) ...[
                Divider(
                  height: 1,
                  indent: 20,
                  endIndent: 20,
                  color: colorScheme.onSurface.withValues(alpha: 0.1),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SegmentedButton<AudioMode>(
                        showSelectedIcon: false,
                        segments: [
                          for (final mode in reciter.modes)
                            ButtonSegment(
                              value: mode,
                              label: Text(
                                audioModeLabel(localizations, reciter.id, mode),
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                        selected: {mode},
                        onSelectionChanged: (chosen) =>
                            onModeChanged!(chosen.first),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        audioModeDescription(localizations, reciter.id, mode),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
