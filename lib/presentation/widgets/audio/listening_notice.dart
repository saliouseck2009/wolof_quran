import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/arriving_audio.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/surah_mini_player_cubit.dart';
import '../../utils/listening.dart';

/// Says why the next verses of the surah do not come, and what to do about it.
/// Nothing while they come, or while there are enough of them.
class ListeningNotice extends StatelessWidget {
  const ListeningNotice({super.key, required this.state, this.margin});

  final SurahMiniPlayerState state;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final listening = state.listening;
    final block = listening?.block;
    if (listening == null ||
        block == null ||
        !(listening.isWaiting || block == FetchBlock.mobileData)) {
      return const SizedBox.shrink();
    }
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final cubit = context.read<SurahMiniPlayerCubit>();
    final (label, onPressed) = switch (block) {
      // Goes on by itself.
      FetchBlock.offline => (null, null),
      FetchBlock.mobileData => (
        localizations.continueDownload,
        cubit.acceptMobileData,
      ),
      _ => (localizations.retry, cubit.retryListening),
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        margin: margin,
        padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 6, 6),
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          color: colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              switch (block) {
                FetchBlock.offline => Icons.wifi_off_rounded,
                FetchBlock.mobileData => Icons.network_cell_rounded,
                _ => Icons.error_outline_rounded,
              },
              size: 20,
              color: colorScheme.onSecondaryContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                block == FetchBlock.mobileData
                    ? localizations.listeningNextOnMobileData(
                        megabytesOf(listening.missingBytes),
                      )
                    : fetchBlockMessage(localizations, block),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
            ),
            if (label != null)
              TextButton(
                onPressed: onPressed,
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.onSecondaryContainer,
                ),
                child: Text(label),
              ),
          ],
        ),
      ),
    );
  }
}
