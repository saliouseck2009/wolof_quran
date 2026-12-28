import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/layout/breakpoints.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/quran_settings_cubit.dart';
import '../../cubits/surah_mini_player_cubit.dart';
import '../bottom_edge.dart';
import '../seasonal/night_sky.dart';
import 'listening_notice.dart';
import 'player_parts.dart';
import 'verse_ring.dart';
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

// ── Layout ────────────────────────────────────────────────────────────────────

enum _PlayerPart { header, artwork, controls, afterListening }

/// The header and the controls take what they need, then the card « Après
/// l'écoute », which scrolls when large text leaves it too little room. The
/// artwork has the rest.
class _PlayerLayout extends MultiChildLayoutDelegate {
  _PlayerLayout();

  /// Kept for the ring and the name of the surah when the card is tall.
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

// ── Content ───────────────────────────────────────────────────────────────────

class _FullscreenContent extends StatelessWidget {
  final SurahMiniPlayerState state;

  const _FullscreenContent({required this.state});

  static const double _controlsWidth = 560;

  @override
  Widget build(BuildContext context) {
    final colors = PlayerColors.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // White icons on the green, in both themes.
      value: SystemUiOverlayStyle.light,
      child: GestureDetector(
        onVerticalDragEnd: (details) {
          if (details.primaryVelocity != null &&
              details.primaryVelocity! > 300) {
            _dismiss(context);
          }
        },
        child: BottomEdge(
          color: colors.background,
          child: Scaffold(
            backgroundColor: colors.background,
            body: DecoratedBox(
              decoration: seasonalSky(
                context,
                BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [colors.deep, colors.background],
                  ),
                ),
              ),
              child: PlayerFont(
                child: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) =>
                        _content(context, constraints, colors),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    BoxConstraints constraints,
    PlayerColors colors,
  ) {
    final nowPlaying = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: _NowPlaying(state: state, colors: colors),
      ),
    );
    // They stop growing on a tablet instead of spanning the window.
    final controls = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _controlsWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListeningNotice(
              state: state,
              margin: const EdgeInsets.only(bottom: 8),
            ),
            PlayerSeekBar(state: state, colors: colors, timesBelow: true),
            const SizedBox(height: 8),
            PlayerTransport(state: state, colors: colors, playSize: 72),
            const SizedBox(height: 18),
            PlayerOptions(state: state, colors: colors),
          ],
        ),
      ),
    );

    // A wide and short window (landscape): the ring sits beside the controls
    // instead of being squeezed above.
    final sideBySide =
        constraints.maxWidth >= Breakpoints.medium &&
        constraints.maxWidth > constraints.maxHeight * 1.2;
    return CustomMultiChildLayout(
      delegate: _PlayerLayout(),
      children: [
        LayoutId(
          id: _PlayerPart.header,
          child: _FullscreenHeader(
            colors: colors,
            onCollapse: () => _dismiss(context),
          ),
        ),
        if (sideBySide)
          LayoutId(
            id: _PlayerPart.artwork,
            child: Row(
              children: [
                Expanded(child: nowPlaying),
                Expanded(
                  child: Center(child: SingleChildScrollView(child: controls)),
                ),
              ],
            ),
          )
        else ...[
          LayoutId(id: _PlayerPart.artwork, child: nowPlaying),
          LayoutId(
            id: _PlayerPart.controls,
            child: Padding(
              // Lower than half of a tall screen, but not at its very edge.
              padding: EdgeInsets.only(
                top: 4,
                bottom: constraints.maxHeight >= 700 ? 40 : 12,
              ),
              child: controls,
            ),
          ),
        ],
        // Quiz « Après l'écoute »: nothing unless a passage of this surah
        // waits.
        LayoutId(
          id: _PlayerPart.afterListening,
          child: SingleChildScrollView(
            child: AfterListeningCard(surah: state.surahNumber),
          ),
        ),
      ],
    );
  }

  void _dismiss(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }
}

class _FullscreenHeader extends StatelessWidget {
  final PlayerColors colors;
  final VoidCallback onCollapse;

  const _FullscreenHeader({required this.colors, required this.onCollapse});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        children: [
          IconButton(
            onPressed: onCollapse,
            tooltip: localizations.collapsePlayer,
            style: IconButton.styleFrom(
              backgroundColor: colors.button,
              foregroundColor: colors.content,
              fixedSize: const Size.square(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            iconSize: 28,
            icon: const Icon(Icons.keyboard_arrow_down),
          ),
          Expanded(
            child: Text(
              localizations.nowPlaying,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.muted,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // As wide as the button, so that the title is in the middle.
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

/// The verses of the surah in a ring, then its name and who recites it.
class _NowPlaying extends StatelessWidget {
  final SurahMiniPlayerState state;
  final PlayerColors colors;

  const _NowPlaying({required this.state, required this.colors});

  @override
  Widget build(BuildContext context) {
    final surah = state.surahNumber;
    final verse = playerVerseLabel(context, state);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Room for a larger ring on a tablet.
          final most = constraints.maxWidth >= 480 ? 340.0 : 272.0;
          final size = (constraints.maxHeight - 96).clamp(150.0, most);

          // While the player opens, or with a long title in large text, all
          // of it shrinks rather than overflowing.
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: constraints.maxWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VerseRing(
                    verse: state.verseNumber ?? 0,
                    count: surah == null ? 0 : quran.getVerseCount(surah),
                    size: size,
                    color: colors.gold,
                    trackColor: colors.track,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PlayerArabicName(surah: surah, size: size * 0.24),
                        if (verse != null)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              verse,
                              style: TextStyle(
                                color: colors.content,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    playerSurahName(context, state),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.content,
                      fontSize: 27,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    playerReciterName(context, state.reciterId),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.muted, fontSize: 14.5),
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
