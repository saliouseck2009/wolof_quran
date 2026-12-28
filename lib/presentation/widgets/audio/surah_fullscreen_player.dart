import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/layout/breakpoints.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../domain/entities/audio_mode.dart';
import '../../../domain/entities/reciter.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/audio_availability_cubit.dart';
import '../../cubits/audio_management_cubit.dart';
import '../../cubits/quran_settings_cubit.dart';
import '../../cubits/reciter_cubit.dart';
import '../../cubits/surah_mini_player_cubit.dart';
import '../../utils/audio_mode_label.dart';
import 'listening_notice.dart';
import '../audio_download_to_play_modal.dart';
import '../seasonal/night_sky.dart';
import '../../views/quiz/after_listening_pages.dart';

/// Full-screen audio player page.
/// Opened via [buildFullscreenRoute] — a slide-up PageRoute.
/// Dismiss by swiping down or tapping the collapse button.
class SurahFullscreenPlayer extends StatelessWidget {
  const SurahFullscreenPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SurahMiniPlayerCubit, SurahMiniPlayerState>(
      listenWhen: (previous, current) => previous.uiState != current.uiState,
      listener: (context, state) {
        // Pop only when playback is no longer active.
        // This avoids accidental fullscreen exits on transient UI state changes.
        if ((state.uiState == SurahMiniPlayerUiState.hidden ||
                !state.hasActiveSurah) &&
            Navigator.of(context).canPop()) {
          // A quiz screen opened from the player (« Après l'écoute ») can be
          // on top: remove this route only, never the screen above it.
          final route = ModalRoute.of(context);
          if (route != null && !route.isCurrent) {
            Navigator.of(context).removeRoute(route);
          } else {
            Navigator.of(context).pop();
          }
        }
      },
      builder: (context, state) {
        return PopScope<void>(
          // Whatever closes the page (the collapse button, a swipe, the back
          // of Android), the mini player comes back.
          onPopInvokedWithResult: (didPop, _) {
            final player = context.read<SurahMiniPlayerCubit>();
            if (didPop &&
                player.state.uiState == SurahMiniPlayerUiState.fullscreen) {
              player.closeFullscreen();
            }
          },
          child: _FullscreenContent(state: state),
        );
      },
    );
  }
}

// ── Theme tokens ──────────────────────────────────────────────────────────────

/// All theme-aware color values computed once and threaded through sub-widgets.
class _ThemeTokens {
  final bool isDark;
  final Color accent; // primary action color
  final Color content; // main text / icon color
  final Color muted; // secondary text / icon color
  final Color disabled; // disabled icon color

  const _ThemeTokens({
    required this.isDark,
    required this.accent,
    required this.content,
    required this.muted,
    required this.disabled,
  });

  factory _ThemeTokens.of(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = cs.brightness == Brightness.dark;
    return _ThemeTokens(
      isDark: dark,
      // Dark: lighter teal for readability; Light: deep teal primary.
      accent: dark ? cs.tertiary : cs.primary,
      content: dark ? Colors.white : cs.onSurface,
      muted: dark ? Colors.white.withValues(alpha: 0.6) : cs.onSurfaceVariant,
      disabled: dark
          ? Colors.white.withValues(alpha: 0.3)
          : cs.onSurface.withValues(alpha: 0.3),
    );
  }
}

// ── Layout ────────────────────────────────────────────────────────────────────

enum _PlayerPart { header, artwork, controls, afterListening }

/// The header and the controls take what they need, then the card « Après
/// l'écoute », which scrolls when large text leaves it too little room. The
/// artwork has the rest.
class _PlayerLayout extends MultiChildLayoutDelegate {
  _PlayerLayout();

  /// Kept for the name of the surah when the card is tall.
  static const double _leastArtwork = 90;

  @override
  void performLayout(Size size) {
    final width = BoxConstraints(maxWidth: size.width);
    final header = layoutChild(
      _PlayerPart.header,
      BoxConstraints.tightFor(width: size.width),
    ).height;
    var controls = Size.zero;
    if (hasChild(_PlayerPart.controls)) {
      controls = layoutChild(_PlayerPart.controls, width);
    }
    final free = (size.height - header - controls.height).clamp(
      0.0,
      double.infinity,
    );
    final card = layoutChild(
      _PlayerPart.afterListening,
      BoxConstraints.tightFor(
        width: size.width,
      ).copyWith(maxHeight: math.max(free - _leastArtwork, free * 0.6)),
    ).height;
    layoutChild(
      _PlayerPart.artwork,
      BoxConstraints.tight(Size(size.width, free - card)),
    );
    positionChild(_PlayerPart.header, Offset.zero);
    positionChild(_PlayerPart.artwork, Offset(0, header));
    if (hasChild(_PlayerPart.controls)) {
      positionChild(
        _PlayerPart.controls,
        Offset((size.width - controls.width) / 2, header + free - card),
      );
    }
    positionChild(_PlayerPart.afterListening, Offset(0, size.height - card));
  }

  @override
  bool shouldRelayout(_PlayerLayout oldDelegate) => false;
}

// ── Main content ──────────────────────────────────────────────────────────────

class _FullscreenContent extends StatelessWidget {
  final SurahMiniPlayerState state;

  const _FullscreenContent({required this.state});

  static const double _controlsWidth = 560;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final t = _ThemeTokens.of(context);
    final activeReciterName =
        _nameOf(
          state.reciterId,
          context.watch<QuranSettingsCubit>().state.selectedReciter,
          context.watch<ReciterCubit?>()?.state,
        ) ??
        _formatReciterName(state.reciterId);
    final isPlaying =
        state.playerState == AudioPlayerState.playing ||
        state.playerState == AudioPlayerState.loading;
    final total = state.duration ?? Duration.zero;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Status-bar icons: white on dark background, dark on light background.
      value: t.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: GestureDetector(
        onVerticalDragEnd: (details) {
          if (details.primaryVelocity != null &&
              details.primaryVelocity! > 300) {
            _dismiss(context);
          }
        },
        child: Scaffold(
          backgroundColor: colorScheme.surface,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final header = _FullscreenHeader(
                  tokens: t,
                  reciterName: activeReciterName,
                  onCollapse: () => _dismiss(context),
                );
                final nowPlaying = Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Center(
                    child: _CenterNowPlayingCard(
                      state: state,
                      tokens: t,
                      surahTitle: _surahTitleWithNumber(
                        context,
                        state.surahNumber,
                        fallbackName: state.surahName,
                      ),
                    ),
                  ),
                );
                // Seek bar, transport buttons and repeat mode; they stop
                // growing on a tablet instead of spanning the window.
                final controls = ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _controlsWidth),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListeningNotice(
                        state: state,
                        margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      ),
                      // Players read from left to right in every language, like
                      // their arrows.
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: _SeekBar(state: state, total: total, tokens: t),
                      ),
                      const SizedBox(height: 12),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: _FullscreenControls(
                          state: state,
                          isPlaying: isPlaying,
                          tokens: t,
                          colorScheme: colorScheme,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: () => context
                                .read<SurahMiniPlayerCubit>()
                                .cyclePlaybackMode(),
                            icon: Icon(
                              _playbackModeIcon(state.playbackMode),
                              color: state.playbackMode == PlaybackMode.off
                                  ? t.content.withValues(alpha: 0.6)
                                  : t.accent,
                            ),
                            tooltip: _playbackModeTooltip(
                              AppLocalizations.of(context)!,
                              state.playbackMode,
                            ),
                          ),
                          _AudioContentButton(state: state, tokens: t),
                        ],
                      ),
                    ],
                  ),
                );

                // A wide and short window (landscape): the artwork sits
                // beside the controls instead of being squeezed above.
                final sideBySide =
                    constraints.maxWidth >= Breakpoints.medium &&
                    constraints.maxWidth > constraints.maxHeight * 1.2;
                return CustomMultiChildLayout(
                  delegate: _PlayerLayout(),
                  children: [
                    LayoutId(id: _PlayerPart.header, child: header),
                    if (sideBySide)
                      LayoutId(
                        id: _PlayerPart.artwork,
                        child: Row(
                          children: [
                            Expanded(child: nowPlaying),
                            Expanded(
                              child: Center(
                                child: SingleChildScrollView(child: controls),
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      LayoutId(id: _PlayerPart.artwork, child: nowPlaying),
                      LayoutId(
                        id: _PlayerPart.controls,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: controls,
                        ),
                      ),
                    ],
                    // Quiz « Après l'écoute »: nothing unless a passage of
                    // this surah waits.
                    LayoutId(
                      id: _PlayerPart.afterListening,
                      child: SingleChildScrollView(
                        child: AfterListeningCard(surah: state.surahNumber),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  void _dismiss(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _FullscreenHeader extends StatelessWidget {
  final _ThemeTokens tokens;
  final String reciterName;
  final VoidCallback onCollapse;

  const _FullscreenHeader({
    required this.tokens,
    required this.reciterName,
    required this.onCollapse,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: onCollapse,
            icon: Icon(
              Icons.keyboard_arrow_down,
              size: 32,
              color: tokens.content,
            ),
            tooltip: AppLocalizations.of(context)!.collapsePlayer,
          ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppLocalizations.of(context)!.nowPlaying,
                    style: TextStyle(
                      color: tokens.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    reciterName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: tokens.content,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Placeholder for symmetry
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _CenterNowPlayingCard extends StatelessWidget {
  final SurahMiniPlayerState state;
  final _ThemeTokens tokens;
  final String surahTitle;

  const _CenterNowPlayingCard({
    required this.state,
    required this.tokens,
    required this.surahTitle,
  });

  @override
  Widget build(BuildContext context) {
    final isPlaying =
        state.playerState == AudioPlayerState.playing ||
        state.playerState == AudioPlayerState.loading;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableHeight = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 420.0;
          // Room for a larger artwork on a tablet; phones keep theirs.
          final maxArtwork = constraints.maxWidth >= 480 ? 340.0 : 260.0;
          final artworkSize = (availableHeight - 124).clamp(140.0, maxArtwork);
          final spacingAfterArtwork = artworkSize >= 220 ? 20.0 : 12.0;
          final spacingBeforeArabic = artworkSize >= 220 ? 6.0 : 4.0;

          // While the player opens, or with a long title in large text, the
          // card shrinks rather than overflowing.
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: constraints.maxWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _SurahArtwork(
                    surahNumber: state.surahNumber,
                    isPlaying: isPlaying,
                    tokens: tokens,
                    size: artworkSize.toDouble(),
                  ),
                  SizedBox(height: spacingAfterArtwork),
                  Text(
                    surahTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: tokens.content,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  SizedBox(height: spacingBeforeArabic),
                  Text(
                    state.surahNumber != null
                        ? quran.getSurahNameArabic(state.surahNumber!)
                        : '',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: tokens.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SurahArtwork extends StatelessWidget {
  final int? surahNumber;
  final bool isPlaying;
  final _ThemeTokens tokens;
  final double size;

  const _SurahArtwork({
    required this.surahNumber,
    required this.isPlaying,
    required this.tokens,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: seasonalSky(
        context,
        BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colorScheme.primary, colorScheme.onPrimaryContainer],
          ),
        ),
        ornaments: true,
      ),
      child: Center(
        child: _AnimatedMusicNote(
          isPlaying: isPlaying,
          iconSize: (size * 0.37).clamp(56.0, 96.0).toDouble(),
        ),
      ),
    );
  }
}

class _AnimatedMusicNote extends StatefulWidget {
  final bool isPlaying;
  final double iconSize;

  const _AnimatedMusicNote({required this.isPlaying, required this.iconSize});

  @override
  State<_AnimatedMusicNote> createState() => _AnimatedMusicNoteState();
}

class _AnimatedMusicNoteState extends State<_AnimatedMusicNote>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 1.12,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    _opacity = Tween<double>(
      begin: 0.7,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    if (widget.isPlaying) _ctrl.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_AnimatedMusicNote oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!widget.isPlaying && _ctrl.isAnimating) {
      _ctrl.stop();
      _ctrl.animateTo(0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return Transform.scale(
          scale: _scale.value,
          child: Opacity(
            opacity: _opacity.value,
            child: Icon(
              Icons.music_note_rounded,
              color: Colors.white,
              size: widget.iconSize,
            ),
          ),
        );
      },
    );
  }
}

/// The one who is heard, who may no longer be the one selected.
String? _nameOf(String? id, Reciter? selected, ReciterState? reciters) {
  if (selected?.id == id) return selected?.name;
  if (reciters is! ReciterLoaded) return null;
  for (final reciter in reciters.reciters) {
    if (reciter.id == id) return reciter.name;
  }
  return null;
}

String _formatReciterName(String? reciterId) {
  if (reciterId == null || reciterId.isEmpty) {
    return 'Imam Sarr';
  }

  const aliases = {imamSarrId: 'Imam Sarr', wolofArchiveId: 'Imam Sarr'};
  final alias = aliases[reciterId.toLowerCase()];
  if (alias != null) {
    return alias;
  }

  final normalized = reciterId
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .trim()
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
      .join(' ');

  return normalized.isEmpty ? 'Imam Sarr' : normalized;
}

IconData _playbackModeIcon(PlaybackMode mode) {
  switch (mode) {
    case PlaybackMode.repeatOne:
      return Icons.repeat_one_rounded;
    case PlaybackMode.repeatAll:
    case PlaybackMode.off:
      return Icons.repeat_rounded;
    case PlaybackMode.shuffle:
      return Icons.shuffle_rounded;
  }
}

String _playbackModeTooltip(AppLocalizations localizations, PlaybackMode mode) {
  switch (mode) {
    case PlaybackMode.off:
      return localizations.playbackModeOff;
    case PlaybackMode.repeatOne:
      return localizations.playbackModeRepeatOne;
    case PlaybackMode.repeatAll:
      return localizations.playbackModeRepeatAll;
    case PlaybackMode.shuffle:
      return localizations.playbackModeShuffle;
  }
}

// ── Controls ──────────────────────────────────────────────────────────────────

class _FullscreenControls extends StatelessWidget {
  final SurahMiniPlayerState state;
  final bool isPlaying;
  final _ThemeTokens tokens;
  final ColorScheme colorScheme;

  const _FullscreenControls({
    required this.state,
    required this.isPlaying,
    required this.tokens,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SurahMiniPlayerCubit>();
    final t = tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Previous
          IconButton(
            onPressed: state.canGoPrevious ? cubit.playPreviousSurah : null,
            icon: Icon(
              Icons.skip_previous_rounded,
              color: state.canGoPrevious ? t.content : t.disabled,
            ),
            iconSize: 36,
            tooltip: AppLocalizations.of(context)!.previousSurah,
          ),
          // Rewind 10s
          IconButton(
            onPressed: state.isSeekReady
                ? () => cubit.seekBySeconds(-10)
                : null,
            icon: Icon(
              Icons.replay_10_rounded,
              color: state.isSeekReady ? t.content : t.disabled,
            ),
            iconSize: 32,
            tooltip: AppLocalizations.of(context)!.rewind10s,
          ),
          // Play / Pause
          _PlayPauseButton(
            isPlaying: isPlaying,
            tokens: t,
            colorScheme: colorScheme,
            onTap: cubit.togglePlayPause,
          ),
          // Forward 10s
          IconButton(
            onPressed: state.isSeekReady ? () => cubit.seekBySeconds(10) : null,
            icon: Icon(
              Icons.forward_10_rounded,
              color: state.isSeekReady ? t.content : t.disabled,
            ),
            iconSize: 32,
            tooltip: AppLocalizations.of(context)!.forward10s,
          ),
          // Next
          IconButton(
            onPressed: state.canGoNext ? cubit.playNextSurah : null,
            icon: Icon(
              Icons.skip_next_rounded,
              color: state.canGoNext ? t.content : t.disabled,
            ),
            iconSize: 36,
            tooltip: AppLocalizations.of(context)!.nextSurah,
          ),
        ],
      ),
    );
  }
}

// ── What is heard ─────────────────────────────────────────────────────────────

/// Says what is heard, « Coran et wolof » or « Coran seul » for instance, and
/// switches between the two. It changes the setting of the reciter itself: a
/// choice for this time only would contradict the list of reciters.
class _AudioContentButton extends StatelessWidget {
  const _AudioContentButton({required this.state, required this.tokens});

  final SurahMiniPlayerState state;
  final _ThemeTokens tokens;

  Future<void> _switch(BuildContext context, Reciter reciter) async {
    final settings = context.read<QuranSettingsCubit>();
    final player = context.read<SurahMiniPlayerCubit>();
    final surah = state.surahNumber;
    final target = reciter.modes.firstWhere((mode) => mode != state.mode);

    if (!player.listensAtOnce &&
        needsWolofArchive(reciter.id, target) &&
        surah != null) {
      final wolof = await context.read<AudioManagementCubit>().missingWolof(
        reciter.id,
        surah,
        mode: target,
      );
      if (!context.mounted) return;
      if (wolof.isMissing) {
        final choice = await showAudioDownloadToPlayModal(
          context: context,
          reciterId: reciter.id,
          surahNumber: surah,
          surahName: state.surahName ?? quran.getSurahName(surah),
          isAvailableRemotely: context
              .read<AudioAvailabilityCubit>()
              .state
              .isSurahAvailable(reciter.id, surah),
          mode: target,
        );
        if (choice != AudioDownloadChoice.downloaded) return;
      }
    }

    if (settings.state.audioModeOf(reciter.id) == target) {
      // Heard in Arabic for one time: only the player has to change.
      await player.reloadAudio();
    } else {
      await settings.updateAudioMode(reciter, target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<QuranSettingsCubit>().state;
    final reciter = settings.selectedReciter;
    if (reciter == null ||
        reciter.id != state.reciterId ||
        reciter.modes.length < 2) {
      return const SizedBox.shrink();
    }
    final localizations = AppLocalizations.of(context)!;
    final isUsual = state.mode == reciter.modes.first;
    final colorScheme = Theme.of(context).colorScheme;

    return Flexible(
      child: Tooltip(
        message: localizations.changeAudioContent,
        child: TextButton.icon(
          onPressed: () => _switch(context, reciter),
          style: TextButton.styleFrom(
            foregroundColor: isUsual ? tokens.muted : colorScheme.onPrimary,
            backgroundColor: isUsual ? null : colorScheme.primary,
            // Small to the eye, 48 pixels high under the finger.
            minimumSize: const Size(48, 32),
            tapTargetSize: MaterialTapTargetSize.padded,
            visualDensity: VisualDensity.standard,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          icon: const Icon(Icons.swap_horiz_rounded, size: 20),
          label: Text(
            audioModeLabel(localizations, reciter.id, state.mode),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

// ── Play / Pause button ───────────────────────────────────────────────────────

class _PlayPauseButton extends StatelessWidget {
  final bool isPlaying;
  final _ThemeTokens tokens;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  const _PlayPauseButton({
    required this.isPlaying,
    required this.tokens,
    required this.colorScheme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = tokens;

    // Dark: white circle with teal icon (pop on dark bg).
    // Light: teal circle with white icon (standard FilledButton look).
    final circleBg = t.isDark ? Colors.white : t.accent;
    final iconColor = t.isDark ? colorScheme.primary : Colors.white;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(color: circleBg, shape: BoxShape.circle),
        child: Icon(
          isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          size: 38,
          color: iconColor,
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

/// Returns the surah name in the language currently selected by the user.
String _localizedSurahName(
  BuildContext context,
  int? surahNumber, {
  String? fallbackName,
}) {
  if (surahNumber == null) return '';
  final settingsCubit = context.read<QuranSettingsCubit?>();
  if (settingsCubit == null) {
    final fallback = fallbackName?.trim();
    if (fallback != null && fallback.isNotEmpty) {
      return fallback;
    }
    return quran.getSurahNameEnglish(surahNumber);
  }
  final translation = settingsCubit.state.selectedTranslation;
  return QuranSettingsCubit.getSurahNameInTranslation(surahNumber, translation);
}

String _surahTitleWithNumber(
  BuildContext context,
  int? surahNumber, {
  String? fallbackName,
}) {
  if (surahNumber == null) {
    return _localizedSurahName(
      context,
      surahNumber,
      fallbackName: fallbackName,
    );
  }
  return '$surahNumber. ${_localizedSurahName(context, surahNumber, fallbackName: fallbackName)}';
}

String _formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final seconds = duration.inSeconds.remainder(60);
  if (hours > 0) {
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}

// ── Route helper ──────────────────────────────────────────────────────────────

/// Pushes the fullscreen player with a slide-up animation.
/// The cubits are taken from [context], so they must be available above.
Route<void> buildFullscreenRoute(BuildContext context) {
  // Read now: what opened the page is gone when it is built again, when the
  // phone goes from light to dark for instance.
  final player = context.read<SurahMiniPlayerCubit>();
  final settings = context.read<QuranSettingsCubit>();
  return PageRouteBuilder<void>(
    fullscreenDialog: true,
    opaque: true,
    barrierColor: Colors.black,
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return MultiBlocProvider(
        providers: [
          BlocProvider.value(value: player),
          BlocProvider.value(value: settings),
        ],
        child: const SurahFullscreenPlayer(),
      );
    },
    transitionsBuilder: (ctx, animation, secondaryAnimation, child) {
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
            .animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
        child: child,
      );
    },
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 280),
  );
}

// ── Seek bar ──────────────────────────────────────────────────────────────────

class _SeekBar extends StatelessWidget {
  final SurahMiniPlayerState state;
  final Duration total;
  final _ThemeTokens tokens;

  const _SeekBar({
    required this.state,
    required this.total,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    final t = tokens;

    // Dark: white track (contrast on dark bg).
    // Light: primary-colored track (same as rest of app).
    final activeTrack = t.isDark ? Colors.white : t.accent;
    final inactiveTrack = t.isDark
        ? Colors.white.withValues(alpha: 0.3)
        : t.accent.withValues(alpha: 0.2);
    final thumb = t.isDark ? Colors.white : t.accent;
    final overlay = t.isDark
        ? Colors.white.withValues(alpha: 0.15)
        : t.accent.withValues(alpha: 0.12);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
              activeTrackColor: activeTrack,
              inactiveTrackColor: inactiveTrack,
              thumbColor: thumb,
              overlayColor: overlay,
            ),
            child: Slider(
              value: state.position.inMilliseconds
                  .clamp(0, total.inMilliseconds > 0 ? total.inMilliseconds : 0)
                  .toDouble(),
              max: total.inMilliseconds <= 0
                  ? 1
                  : total.inMilliseconds.toDouble(),
              onChanged: !state.isSeekReady || total.inMilliseconds <= 0
                  ? null
                  : (value) {
                      context.read<SurahMiniPlayerCubit>().seek(
                        Duration(milliseconds: value.round()),
                      );
                    },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  state.isSeekReady || state.position > Duration.zero
                      ? _formatDuration(state.position)
                      : '--:--',
                  style: TextStyle(
                    color: t.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  state.isSeekReady ? _formatDuration(total) : '--:--',
                  style: TextStyle(
                    color: t.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
