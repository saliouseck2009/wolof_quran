import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/config/theme/readable_inks.dart';
import '../../core/services/audio_player_service.dart';
import '../../domain/entities/arriving_audio.dart';
import '../../domain/entities/audio_mode.dart';
import '../../l10n/generated/app_localizations.dart';
import '../cubits/audio_availability_cubit.dart';
import '../cubits/audio_management_cubit.dart';
import '../cubits/quran_settings_cubit.dart';
import '../cubits/ayah_playback_cubit.dart';
import '../utils/listening.dart';
import 'audio_download_to_play_modal.dart';
import 'snackbar.dart';

/// A reusable play button widget for ayah audio playback
/// that integrates with QuranSettingsCubit for selected reciter
/// and AyahPlaybackCubit for playback control.
///
/// With a [label] it renders as a pill (icon + text) on [backgroundColor]
/// instead of a bare icon button.
class AyahPlayButton extends StatelessWidget {
  final int surahNumber;
  final int ayahNumber;
  final String? surahName;
  final double size;
  final Color? color;
  final String? label;
  final Color? backgroundColor;

  const AyahPlayButton({
    super.key,
    required this.surahNumber,
    required this.ayahNumber,
    this.surahName,
    this.size = 24.0,
    this.color,
    this.label,
    this.backgroundColor,
  });

  /// The verse is coming.
  Widget _spinner(Color color) => SizedBox.square(
    dimension: size,
    child: Padding(
      padding: EdgeInsets.all(size / 8),
      child: CircularProgressIndicator(strokeWidth: 2, color: color),
    ),
  );

  Widget _pill({
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
    bool isFetching = false,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: isFetching ? _spinner(color) : Icon(icon, size: size, color: color),
      label: Text(
        label!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      style: TextButton.styleFrom(
        foregroundColor: color,
        backgroundColor: backgroundColor,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 16, 0),
        shape: const StadiumBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final resolvedColor = color ?? colorScheme.primaryInk;

    return BlocBuilder<QuranSettingsCubit, QuranSettingsState>(
      builder: (context, settingsState) {
        // Only show button if we have a selected reciter
        if (settingsState.selectedReciter == null) {
          if (label != null) {
            return _pill(
              icon: Icons.play_disabled,
              color: colorScheme.onSurfaceVariant,
              onPressed: null,
            );
          }
          return Icon(
            Icons.play_disabled,
            size: size,
            color: colorScheme.onSurfaceVariant,
          );
        }

        final selectedReciter = settingsState.selectedReciter!;

        return BlocConsumer<AyahPlaybackCubit, AyahPlaybackState>(
          listener: (context, playbackState) {
            // Show error messages
            if (playbackState is AyahPlaybackError &&
                playbackState.surahNumber == surahNumber &&
                playbackState.ayahNumber == ayahNumber) {
              final localizations = AppLocalizations.of(context)!;

              final block = playbackState.block;
              if (block == FetchBlock.closed) {
                unawaited(_offerImamSarr(context));
                return;
              }
              CustomSnackbar.showErrorSnackbar(
                context,
                block == null
                    ? localizations.audioNotAvailable
                    : fetchBlockMessage(localizations, block),
                duration: 3,
              );
            }
          },
          builder: (context, playbackState) {
            return StreamBuilder<AudioPlayerState>(
              stream: AudioPlayerService().playerState,
              builder: (context, playerStateSnapshot) {
                return StreamBuilder<PlayingAudioInfo?>(
                  stream: AudioPlayerService().currentAudio,
                  builder: (context, currentAudioSnapshot) {
                    final playerState =
                        playerStateSnapshot.data ?? AudioPlayerState.idle;
                    final currentAudio = currentAudioSnapshot.data;

                    // Check if this specific ayah is currently playing
                    final isThisAyahPlaying =
                        currentAudio != null &&
                        currentAudio.surahNumber == surahNumber &&
                        currentAudio.verseNumber == ayahNumber &&
                        currentAudio.reciterId == selectedReciter.id;

                    // Check if this ayah is loading
                    final isThisAyahLoading =
                        playbackState is AyahPlaybackLoading &&
                        playbackState.surahNumber == surahNumber &&
                        playbackState.ayahNumber == ayahNumber &&
                        playbackState.reciterId == selectedReciter.id;

                    final isFetching =
                        isThisAyahLoading &&
                        context.read<AyahPlaybackCubit>().fetchesVerses;

                    // Determine the icon and state
                    IconData iconData;
                    if (isThisAyahLoading ||
                        (isThisAyahPlaying &&
                            playerState == AudioPlayerState.loading)) {
                      iconData = Icons.pause;
                    } else if (isThisAyahPlaying &&
                        playerState == AudioPlayerState.playing) {
                      iconData = Icons.pause;
                    } else {
                      iconData = Icons.play_arrow;
                    }

                    if (label != null) {
                      return _pill(
                        icon: iconData,
                        isFetching: isFetching,
                        color: resolvedColor,
                        onPressed: () =>
                            _handlePlayButtonPress(context, selectedReciter.id),
                      );
                    }

                    return IconButton(
                      icon: isFetching
                          ? _spinner(resolvedColor)
                          : isThisAyahLoading
                          ? Icon(
                              iconData,
                              color: isThisAyahPlaying
                                  ? colorScheme.primaryInk
                                  : resolvedColor,
                              size: size,
                            )
                          : Icon(
                              iconData,
                              color: isThisAyahPlaying
                                  ? colorScheme.primaryInk
                                  : resolvedColor,
                              size: size,
                            ),
                      onPressed: () =>
                          _handlePlayButtonPress(context, selectedReciter.id),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _handlePlayButtonPress(
    BuildContext context,
    String reciterId,
  ) async {
    final audioManagementCubit = context.read<AudioManagementCubit>();
    final localizations = AppLocalizations.of(context)!;

    // A verse heard in Arabic this time is paused like any other, without
    // asking for its Wolof again.
    final player = AudioPlayerService();
    final heard = player.currentPlayingAudio;
    if (heard != null &&
        heard.surahNumber == surahNumber &&
        heard.verseNumber == ayahNumber &&
        heard.reciterId == reciterId &&
        (player.currentPlayerState == AudioPlayerState.playing ||
            player.currentPlayerState == AudioPlayerState.paused)) {
      await _toggle(context, reciterId);
      return;
    }

    if (context.read<AyahPlaybackCubit>().fetchesVerses) {
      await _toggle(context, reciterId);
      return;
    }

    final currentAudioState = audioManagementCubit.state;
    final isDownloadingSameSurah =
        currentAudioState is AudioDownloading &&
        currentAudioState.reciterId == reciterId &&
        currentAudioState.surahNumber == surahNumber;
    final isAlreadyInProgressSameSurah =
        currentAudioState is AudioDownloadAlreadyInProgress &&
        currentAudioState.reciterId == reciterId &&
        currentAudioState.surahNumber == surahNumber;

    if (currentAudioState is AudioDownloading && !isDownloadingSameSurah) {
      CustomSnackbar.showSnackbar(
        context,
        localizations.downloadInProgress,
        duration: 2,
      );
      return;
    }

    var isDownloaded = false;
    if (!isDownloadingSameSurah && !isAlreadyInProgressSameSurah) {
      await audioManagementCubit.refreshSurahStatus(reciterId, surahNumber);
      if (!context.mounted) {
        return;
      }
      isDownloaded = audioManagementCubit.isSurahDownloaded(
        reciterId,
        surahNumber,
      );
    }

    if (!isDownloaded ||
        isDownloadingSameSurah ||
        isAlreadyInProgressSameSurah) {
      final availabilityCubit = context.read<AudioAvailabilityCubit>();
      final isAvailableRemotely = availabilityCubit.state.isSurahAvailable(
        reciterId,
        surahNumber,
      );
      final modalSurahName = surahName ?? '${localizations.surah} $surahNumber';
      final choice = await showAudioDownloadToPlayModal(
        context: context,
        reciterId: reciterId,
        surahNumber: surahNumber,
        surahName: modalSurahName,
        isAvailableRemotely: isAvailableRemotely,
      );
      if (!context.mounted || choice == AudioDownloadChoice.dismissed) {
        return;
      }
      await _toggle(
        context,
        reciterId,
        mode: choice == AudioDownloadChoice.arabicThisTime
            ? AudioMode.arabicOnly
            : null,
      );
      return;
    }

    await _toggle(context, reciterId);
  }

  Future<void> _offerImamSarr(BuildContext context) async {
    if (await offerImamSarr(context) && context.mounted) {
      await _toggle(context, imamSarrId);
    }
  }

  Future<void> _toggle(
    BuildContext context,
    String reciterId, {
    AudioMode? mode,
  }) => context.read<AyahPlaybackCubit>().toggleAyahPlayback(
    surahNumber: surahNumber,
    ayahNumber: ayahNumber,
    reciterId: reciterId,
    surahName: surahName,
    mode: mode,
    ask: askMobileDataIn(context),
  );
}
