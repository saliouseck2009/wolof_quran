import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/theme/app_color.dart';
import '../../../core/config/theme/readable_inks.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../domain/entities/audio_mode.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../blocs/surah_download_status_bloc.dart';
import '../../cubits/audio_availability_cubit.dart';
import '../../cubits/audio_management_cubit.dart';
import '../../cubits/quran_settings_cubit.dart';
import '../../cubits/surah_mini_player_cubit.dart';
import '../../utils/audio_error_formatter.dart';
import '../../utils/download_network_guard.dart';
import '../../utils/listening.dart';
import '../audio/opening_indicator.dart';
import '../audio_download_to_play_modal.dart';
import '../snackbar.dart';

enum SurahPlayButtonVariant { pill, icon }

class SurahPlayButton extends StatelessWidget {
  static const Key iconActionKey = Key('surah_play_button_icon_action');

  final int surahNumber;
  final String surahName;
  final SurahPlayButtonVariant variant;

  /// Called when the surah is played or resumed from here.
  final VoidCallback? onPlay;

  const SurahPlayButton({
    super.key,
    required this.surahNumber,
    required this.surahName,
    this.onPlay,
    this.variant = SurahPlayButtonVariant.pill,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return BlocConsumer<QuranSettingsCubit, QuranSettingsState>(
      // What must be downloaded depends on what is heard.
      listenWhen: (previous, current) =>
          previous.selectedReciter?.id == current.selectedReciter?.id &&
          previous.audioMode != current.audioMode,
      listener: (context, settings) =>
          context.read<SurahDownloadStatusBloc>().add(
            RefreshSurahDownloadStatus(
              reciterId: settings.selectedReciter!.id,
              surahNumber: surahNumber,
            ),
          ),
      builder: (context, quranSettingsState) {
        if (quranSettingsState.selectedReciter == null) {
          return const SizedBox.shrink();
        }

        final selectedReciter = quranSettingsState.selectedReciter!;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          final currentState = context.read<SurahDownloadStatusBloc>().state;
          if (currentState is! SurahDownloadStatusLoaded ||
              currentState.reciterId != selectedReciter.id ||
              currentState.surahNumber != surahNumber) {
            context.read<SurahDownloadStatusBloc>().add(
              CheckSurahDownloadStatus(
                reciterId: selectedReciter.id,
                surahNumber: surahNumber,
              ),
            );
          }
        });

        return BlocConsumer<SurahDownloadStatusBloc, SurahDownloadStatusState>(
          listener: (context, downloadStatusState) {
            if (downloadStatusState is SurahDownloadStatusError) {
              final formattedError = formatAudioError(
                downloadStatusState.message,
                localizations,
              );
              CustomSnackbar.showErrorSnackbar(
                context,
                localizations.errorCheckingDownloadStatus(formattedError),
                duration: 3,
              );
            }
          },
          builder: (context, downloadStatusState) {
            if (downloadStatusState is SurahDownloadStatusLoading ||
                downloadStatusState is SurahDownloadStatusInitial) {
              if (variant == SurahPlayButtonVariant.icon) {
                final iconColor =
                    Theme.of(context).iconTheme.color ??
                    Theme.of(context).colorScheme.onPrimary;
                return SizedBox(
                  key: iconActionKey,
                  width: 40,
                  height: 40,
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(iconColor),
                      ),
                    ),
                  ),
                );
              }

              final colorScheme = Theme.of(context).colorScheme;
              final isDark = colorScheme.brightness == Brightness.dark;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Container(
                  width: 140,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isDark
                        ? colorScheme.surfaceContainerHigh
                        : Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            if (downloadStatusState is! SurahDownloadStatusLoaded) {
              if (variant == SurahPlayButtonVariant.icon) {
                return IconButton(
                  key: iconActionKey,
                  onPressed: null,
                  tooltip: localizations.checkFailed,
                  icon: const Icon(Icons.error_outline, size: 22),
                );
              }

              final colorScheme = Theme.of(context).colorScheme;
              final isDark = colorScheme.brightness == Brightness.dark;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? colorScheme.surfaceContainerHigh
                        : Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: Colors.white.withValues(alpha: 0.7),
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        localizations.checkFailed,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final isDownloaded = downloadStatusState.isDownloaded;
            final isAvailableRemotely = context
                .watch<AudioAvailabilityCubit>()
                .state
                .isSurahAvailable(selectedReciter.id, surahNumber);

            if (!isDownloaded &&
                !(isAvailableRemotely && listensAtOnce(context))) {
              return _DownloadSurahButton(
                reciterId: selectedReciter.id,
                surahNumber: surahNumber,
                surahName: surahName,
                isAvailableRemotely: isAvailableRemotely,
                variant: variant,
              );
            }

            return _PlaySurahButton(
              onPlay: onPlay,
              selectedReciter: selectedReciter.id,
              surahNumber: surahNumber,
              surahName: surahName,
              variant: variant,
            );
          },
        );
      },
    );
  }
}

class _DownloadSurahButton extends StatelessWidget {
  final String reciterId;
  final int surahNumber;
  final String surahName;
  final bool isAvailableRemotely;
  final SurahPlayButtonVariant variant;

  const _DownloadSurahButton({
    required this.reciterId,
    required this.surahNumber,
    required this.surahName,
    required this.isAvailableRemotely,
    required this.variant,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    if (!isAvailableRemotely) {
      if (variant == SurahPlayButtonVariant.icon) {
        return IconButton(
          key: SurahPlayButton.iconActionKey,
          onPressed: null,
          tooltip: localizations.audioNotYetAvailableShort,
          icon: const Icon(Icons.download_for_offline_outlined, size: 22),
        );
      }

      final bgColor = isDark
          ? colorScheme.surfaceContainer
          : Colors.white.withValues(alpha: 0.2);
      final fgColor = isDark ? colorScheme.onSurfaceVariant : Colors.white70;

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: ElevatedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.download_for_offline_outlined, size: 20),
          label: Text(
            localizations.audioNotYetAvailableShort,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: bgColor,
            foregroundColor: fgColor,
            disabledBackgroundColor: bgColor,
            disabledForegroundColor: fgColor,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
            ),
          ),
        ),
      );
    }

    return BlocConsumer<AudioManagementCubit, AudioManagementState>(
      listenWhen: (previous, current) {
        if (previous is AudioDownloading &&
            previous.reciterId == reciterId &&
            previous.surahNumber == surahNumber) {
          return current is AudioManagementLoaded ||
              current is AudioManagementError;
        }
        if (current is AudioDownloadAlreadyInProgress) {
          return current.reciterId == reciterId &&
              current.surahNumber == surahNumber;
        }
        return false;
      },
      listener: (context, currentState) {
        if (currentState is AudioManagementLoaded) {
          final didCompleteDownload =
              currentState
                  .getSurahStatus(reciterId, surahNumber)
                  ?.isDownloaded ==
              true;
          if (!didCompleteDownload) {
            return;
          }
          context.read<SurahDownloadStatusBloc>().add(
            RefreshSurahDownloadStatus(
              reciterId: reciterId,
              surahNumber: surahNumber,
            ),
          );
          CustomSnackbar.showSnackbar(
            context,
            localizations.downloadedSuccessfully(surahName),
          );
        } else if (currentState is AudioManagementError) {
          final formattedError = formatAudioError(
            currentState.message,
            localizations,
          );
          CustomSnackbar.showSnackbar(
            context,
            localizations.downloadFailedWithError(formattedError),
            duration: 5,
          );
        } else if (currentState is AudioDownloadAlreadyInProgress) {
          CustomSnackbar.showSnackbar(
            context,
            localizations.surahDownloadAlreadyInProgress,
            duration: 2,
          );
        }
      },
      builder: (context, currentState) {
        final isDownloading =
            currentState is AudioDownloading &&
            currentState.reciterId == reciterId &&
            currentState.surahNumber == surahNumber;

        if (isDownloading) {
          final progressPercent = (currentState.progress * 100).toInt();

          if (variant == SurahPlayButtonVariant.icon) {
            final iconColor =
                Theme.of(context).iconTheme.color ??
                Theme.of(context).colorScheme.onPrimary;
            return SizedBox(
              key: SurahPlayButton.iconActionKey,
              width: 40,
              height: 40,
              child: Tooltip(
                message: '${localizations.downloading} $progressPercent%',
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        value: currentState.progress,
                        strokeWidth: 2,
                        color: iconColor.withValues(alpha: 0.95),
                        backgroundColor: iconColor.withValues(alpha: 0.25),
                      ),
                    ),
                    Icon(Icons.download_outlined, size: 20, color: iconColor),
                  ],
                ),
              ),
            );
          }

          final bgColor = isDark
              ? colorScheme.surfaceContainerHigh
              : Colors.white.withValues(alpha: 0.2);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      value: currentState.progress,
                      strokeWidth: 2,
                      color: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${localizations.downloading} $progressPercent%',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (variant == SurahPlayButtonVariant.icon) {
          return IconButton(
            key: SurahPlayButton.iconActionKey,
            onPressed: () => _handleDownloadPressed(context),
            tooltip: localizations.downloadToPlay,
            icon: const Icon(Icons.download_outlined, size: 22),
          );
        }

        final bgColor = isDark
            ? colorScheme.surfaceContainer
            : Colors.white.withValues(alpha: 0.2);
        final fgColor = isDark ? colorScheme.onSurface : Colors.white;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: ElevatedButton.icon(
            onPressed: () => _handleDownloadPressed(context),
            icon: const Icon(Icons.download_outlined, size: 20),
            label: Text(
              localizations.downloadToPlay,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: bgColor,
              foregroundColor: fgColor,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleDownloadPressed(BuildContext context) async {
    // Only the Wolof is missing: the recitation can be heard already.
    final wolof = await context.read<AudioManagementCubit>().missingWolof(
      reciterId,
      surahNumber,
    );
    if (!context.mounted) return;
    if (wolof.isMissing) {
      final choice = await showAudioDownloadToPlayModal(
        context: context,
        reciterId: reciterId,
        surahNumber: surahNumber,
        surahName: surahName,
        isAvailableRemotely: isAvailableRemotely,
      );
      if (!context.mounted || choice == AudioDownloadChoice.dismissed) return;
      await _playSurah(
        context,
        reciterId,
        surahNumber,
        surahName,
        mode: choice == AudioDownloadChoice.arabicThisTime
            ? AudioMode.arabicOnly
            : null,
      );
      return;
    }

    final canProceed = await DownloadNetworkGuard.confirmManualDownload(
      context,
    );
    if (!canProceed || !context.mounted) {
      return;
    }

    final audioState = context.read<AudioManagementCubit>().state;
    if (audioState is AudioDownloading) {
      final localizations = AppLocalizations.of(context)!;
      final isSameSurah =
          audioState.reciterId == reciterId &&
          audioState.surahNumber == surahNumber;
      CustomSnackbar.showSnackbar(
        context,
        isSameSurah
            ? localizations.surahDownloadAlreadyInProgress
            : localizations.downloadInProgress,
        duration: 2,
      );
      return;
    }

    context.read<AudioManagementCubit>().downloadSurahAudio(
      reciterId,
      surahNumber,
    );
  }
}

class _PlaySurahButton extends StatelessWidget {
  final String selectedReciter;
  final int surahNumber;
  final String surahName;
  final SurahPlayButtonVariant variant;
  final VoidCallback? onPlay;

  const _PlaySurahButton({
    required this.onPlay,
    required this.selectedReciter,
    required this.surahNumber,
    required this.surahName,
    required this.variant,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context)!;
    return BlocListener<AudioManagementCubit, AudioManagementState>(
      listenWhen: (previous, current) {
        if (previous is AudioDownloading && current is AudioManagementLoaded) {
          if (previous.reciterId == selectedReciter &&
              previous.surahNumber == surahNumber) {
            return true;
          }
        }
        return false;
      },
      listener: (context, state) {
        context.read<SurahDownloadStatusBloc>().add(
          RefreshSurahDownloadStatus(
            reciterId: selectedReciter,
            surahNumber: surahNumber,
          ),
        );
      },
      child: BlocBuilder<AudioManagementCubit, AudioManagementState>(
        builder: (context, _) {
          return StreamBuilder<AudioPlayerState>(
            stream: context
                .read<AudioManagementCubit>()
                .audioPlayerService
                .playerState,
            builder: (context, playerStateSnapshot) {
              return StreamBuilder<PlayingAudioInfo?>(
                stream: context
                    .read<AudioManagementCubit>()
                    .audioPlayerService
                    .currentAudio,
                builder: (context, currentAudioSnapshot) {
                  final playerState =
                      playerStateSnapshot.data ?? AudioPlayerState.stopped;
                  final currentAudio = currentAudioSnapshot.data;
                  final audioPlayerService = context
                      .read<AudioManagementCubit>()
                      .audioPlayerService;

                  final isThisSurahPlaying =
                      currentAudio != null &&
                      currentAudio.surahNumber == surahNumber &&
                      currentAudio.reciterId == selectedReciter &&
                      audioPlayerService.isPlayingPlaylist;

                  final isPlaying =
                      isThisSurahPlaying &&
                      (playerState == AudioPlayerState.playing ||
                          playerState == AudioPlayerState.loading);
                  final isPaused =
                      isThisSurahPlaying &&
                      playerState == AudioPlayerState.paused;

                  if (variant == SurahPlayButtonVariant.icon) {
                    return IconButton(
                      key: SurahPlayButton.iconActionKey,
                      tooltip: isPlaying
                          ? localizations.pauseSurah
                          : isPaused
                          ? localizations.resumeSurah
                          : localizations.playSurah,
                      onPressed: () => _handlePlayPressed(
                        context,
                        isThisSurahPlaying: isThisSurahPlaying,
                        isPlaying: isPlaying,
                        isPaused: isPaused,
                        audioPlayerService: audioPlayerService,
                      ),
                      icon: OpeningIndicator(
                        reciterId: selectedReciter,
                        surahNumber: surahNumber,
                        size: 22,
                        child: Icon(
                          isPlaying
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_filled,
                          color: isThisSurahPlaying
                              ? theme.colorScheme.secondary
                              : null,
                          size: 22,
                        ),
                      ),
                    );
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: ElevatedButton.icon(
                      onPressed: () => _handlePlayPressed(
                        context,
                        isThisSurahPlaying: isThisSurahPlaying,
                        isPlaying: isPlaying,
                        isPaused: isPaused,
                        audioPlayerService: audioPlayerService,
                      ),
                      icon: OpeningIndicator(
                        reciterId: selectedReciter,
                        surahNumber: surahNumber,
                        size: 20,
                        child: Icon(
                          isPlaying
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_filled,
                          color: isThisSurahPlaying
                              ? theme.colorScheme.secondary
                              : theme.colorScheme.primaryInk,
                          size: 20,
                        ),
                      ),
                      label: Text(
                        isPlaying
                            ? localizations.pauseSurah
                            : isPaused
                            ? localizations.resumeSurah
                            : localizations.playSurah,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isThisSurahPlaying
                              ? theme.colorScheme.secondary
                              : theme.colorScheme.primaryInk,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            theme.colorScheme.brightness == Brightness.dark
                            ? theme.colorScheme.surfaceContainer
                            : AppColor.pureWhite,
                        foregroundColor: isThisSurahPlaying
                            ? theme.colorScheme.secondary
                            : theme.colorScheme.primaryInk,
                        elevation: isThisSurahPlaying ? 4 : 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                          side: isThisSurahPlaying
                              ? BorderSide(
                                  color: theme.colorScheme.secondary,
                                  width: 2,
                                )
                              : BorderSide.none,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _handlePlayPressed(
    BuildContext context, {
    required bool isThisSurahPlaying,
    required bool isPlaying,
    required bool isPaused,
    required AudioPlayerService audioPlayerService,
  }) async {
    if (!isPlaying) onPlay?.call();
    if (isThisSurahPlaying) {
      if (isPlaying) {
        await audioPlayerService.pause();
      } else if (isPaused) {
        await audioPlayerService.resume();
      }
      return;
    }

    await _playSurah(context, selectedReciter, surahNumber, surahName);
  }
}

/// Plays a whole surah, in [mode] for this time or as set.
Future<void> _playSurah(
  BuildContext context,
  String reciterId,
  int surahNumber,
  String surahName, {
  AudioMode? mode,
}) async {
  if (listensAtOnce(context)) {
    return listenToSurah(
      context,
      reciterId: reciterId,
      surahNumber: surahNumber,
      surahName: surahName,
    );
  }
  final audio = context.read<AudioManagementCubit>();
  await audio.loadAyahAudios(reciterId, surahNumber, mode: mode);
  await audio.playSurahPlaylist(
    reciterId,
    surahNumber,
    surahName: surahName,
    startAyahIndex: 0,
    mode: mode,
  );
  if (!context.mounted) return;
  await context.read<SurahMiniPlayerCubit>().attachToCurrentPlayback(
    expanded: false,
    resetShuffleHistory: true,
  );
}
