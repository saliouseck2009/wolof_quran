import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/layout/breakpoints.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/surah_mini_player_cubit.dart';
import '../bottom_edge.dart';
import 'listening_notice.dart';
import 'player_parts.dart';
import 'surah_fullscreen_player.dart';

/// The surah player over the pages: a panel at the bottom, or the pill it
/// becomes once put away.
class SurahMiniPlayerOverlay extends StatelessWidget {
  const SurahMiniPlayerOverlay({super.key, this.beside});

  /// On the line of the pill, at its end; right above the open panel, which
  /// takes the whole line.
  final Widget? beside;

  static const _pillPadding = EdgeInsets.fromLTRB(16, 0, 16, 14);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SurahMiniPlayerCubit, SurahMiniPlayerState>(
      builder: (context, state) {
        if (state.uiState == SurahMiniPlayerUiState.hidden ||
            state.uiState == SurahMiniPlayerUiState.fullscreen ||
            !state.hasActiveSurah) {
          return const SizedBox.shrink();
        }
        final isExpanded = state.uiState == SurahMiniPlayerUiState.expanded;

        return Padding(
          // On a phone held sideways, the open panel would push what goes
          // with it over the bar of the page.
          padding: EdgeInsets.only(
            top: beside == null || !isExpanded
                ? 0
                : MediaQuery.paddingOf(context).top + kToolbarHeight,
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (beside case final beside? when isExpanded)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        heightFactor: 1,
                        child: SafeArea(
                          top: false,
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                            child: beside,
                          ),
                        ),
                      ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: ContentWidths.sheet,
                      ),
                      child: ListeningNotice(
                        state: state,
                        margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      ),
                    ),
                    // On a short screen, the panel scrolls in what is left.
                    Flexible(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween(
                              begin: const Offset(0, 0.3),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.bottomCenter,
                          children: [...previous, ?current],
                        ),
                        child: isExpanded
                            ? _PlayerPanel(
                                key: const ValueKey('panel'),
                                state: state,
                              )
                            : _PlayerPill(
                                key: const ValueKey('pill'),
                                state: state,
                              ),
                      ),
                    ),
                  ],
                ),
                if (beside case final beside? when !isExpanded)
                  PositionedDirectional(
                    end: 0,
                    bottom: 0,
                    child: SafeArea(
                      top: false,
                      child: Padding(padding: _pillPadding, child: beside),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The player put away: play or pause within the progress of the surah, and
/// its name, which opens the panel.
class _PlayerPill extends StatelessWidget {
  const _PlayerPill({super.key, required this.state});

  final SurahMiniPlayerState state;

  static const double _height = 48;

  @override
  Widget build(BuildContext context) {
    final colors = PlayerColors.of(context);
    final total = state.duration?.inMilliseconds ?? 0;
    // Turns while the next verse is awaited, empty until the length of every
    // verse is known.
    final double? progress = state.listening?.isWaiting ?? false
        ? null
        : state.isSeekReady && total > 0
        ? (state.position.inMilliseconds / total).clamp(0.0, 1.0)
        : 0;
    final verse = playerVerseLabel(context, state);

    return SafeArea(
      top: false,
      child: Padding(
        padding: SurahMiniPlayerOverlay._pillPadding,
        child: Align(
          alignment: AlignmentDirectional.bottomStart,
          heightFactor: 1,
          child: Material(
            color: colors.background,
            shape: const StadiumBorder(),
            elevation: 6,
            shadowColor: Colors.black54,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: context.read<SurahMiniPlayerCubit>().expand,
              child: SizedBox(
                height: _height,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: _height,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.square(
                            dimension: _height - 7,
                            child: ExcludeSemantics(
                              child: CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 3,
                                strokeCap: StrokeCap.round,
                                color: colors.gold,
                                backgroundColor: colors.track,
                              ),
                            ),
                          ),
                          // The whole square answers to the finger.
                          PlayerPlayButton(
                            isPlaying: isHeard(state),
                            size: _height,
                            discSize: 30,
                            colors: colors,
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: [
                        playerSurahName(context, state),
                        ?verse,
                      ].join(', '),
                      excludeSemantics: true,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: 6,
                          end: 20,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            maxWidth: 140,
                          ),
                          child: PlayerArabicName(
                            surah: state.surahNumber,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerPanel extends StatelessWidget {
  const _PlayerPanel({super.key, required this.state});

  final SurahMiniPlayerState state;

  static const _corners = BorderRadius.vertical(top: Radius.circular(28));

  void _openFullscreen(BuildContext context) {
    context.read<SurahMiniPlayerCubit>().openFullscreen();
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(buildFullscreenRoute(context));
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SurahMiniPlayerCubit>();
    final localizations = AppLocalizations.of(context)!;
    final colors = PlayerColors.of(context);
    final media = MediaQuery.of(context);

    return BottomEdge(
      color: colors.background,
      child: GestureDetector(
        onVerticalDragEnd: (details) {
          if ((details.primaryVelocity ?? 0) > 250) cubit.collapse();
        },
        child: Container(
          // Full width on a phone, a centred panel on a tablet.
          width: double.infinity,
          constraints: BoxConstraints(
            maxWidth: ContentWidths.sheet,
            maxHeight: media.size.height * 0.8,
          ),
          decoration: const BoxDecoration(
            borderRadius: _corners,
            // Upwards only: below, it would show on the edge of the screen.
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 12,
                offset: Offset(0, -12),
              ),
            ],
          ),
          child: Material(
            color: colors.background,
            borderRadius: _corners,
            clipBehavior: Clip.antiAlias,
            // As high as its content, whatever the size of the texts. It only
            // scrolls when the screen is too short for it.
            child: PlayerFont(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(bottom: media.padding.bottom + 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Handle(colors: colors, onTap: cubit.collapse),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        24,
                        0,
                        12,
                        0,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              playerVerseLabel(context, state) ?? '',
                              style: TextStyle(
                                color: colors.muted,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _openFullscreen(context),
                            tooltip: localizations.fullScreen,
                            color: colors.content,
                            iconSize: 20,
                            icon: const Icon(Icons.open_in_full_rounded),
                          ),
                          IconButton(
                            onPressed: cubit.closePlayer,
                            tooltip: localizations.close,
                            color: colors.content,
                            iconSize: 22,
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        spacing: 16,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  playerSurahName(context, state),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.content,
                                    fontSize: 23,
                                    height: 1.2,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  playerReciterName(context, state.reciterId),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 120),
                            child: PlayerArabicName(
                              surah: state.surahNumber,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: PlayerSeekBar(state: state, colors: colors),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: PlayerTransport(
                        state: state,
                        colors: colors,
                        playSize: 64,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: PlayerOptions(state: state, colors: colors),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Says that the panel can be pulled down; a touch puts it away too.
class _Handle extends StatelessWidget {
  const _Handle({required this.colors, required this.onTap});

  final PlayerColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: AppLocalizations.of(context)!.collapsePlayer,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 24,
        child: Center(
          child: Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: colors.disabled,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    ),
  );
}
