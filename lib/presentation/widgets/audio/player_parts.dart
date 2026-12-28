import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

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
import '../../utils/home_card_colors.dart';
import '../audio_download_to_play_modal.dart';

/// What the three sizes of the surah player share: its colours, its seek bar
/// and its buttons.

/// The player is a green surface in the light and in the dark theme, like the
/// card at the top of the home page.
class PlayerColors {
  const PlayerColors._({required this.background, required this.deep});

  factory PlayerColors.of(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = homeHeroColor(scheme);
    return PlayerColors._(
      background: background,
      deep: Color.lerp(
        background,
        Colors.black,
        scheme.brightness == Brightness.dark ? 0.45 : 0.27,
      )!,
    );
  }

  final Color background;

  /// The top of the full-screen player, and the icon on the white button.
  final Color deep;

  Color get gold => homeHeroGold;
  Color get content => Colors.white;
  Color get muted => Colors.white.withValues(alpha: 0.8);
  Color get disabled => Colors.white.withValues(alpha: 0.38);
  Color get track => Colors.white.withValues(alpha: 0.2);
  Color get button => Colors.white.withValues(alpha: 0.14);
}

/// The font of the app: the default text of a [Material] is in the one of the
/// phone.
class PlayerFont extends StatelessWidget {
  const PlayerFont({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: const TextStyle(fontFamily: 'Poppins'),
    child: child,
  );
}

bool isHeard(SurahMiniPlayerState state) =>
    state.playerState == AudioPlayerState.playing ||
    state.playerState == AudioPlayerState.loading;

/// The name of the surah in the language of the translation chosen.
String playerSurahName(BuildContext context, SurahMiniPlayerState state) {
  final surah = state.surahNumber;
  if (surah == null) return '';
  final settings = context.read<QuranSettingsCubit?>();
  if (settings == null) {
    final name = state.surahName?.trim() ?? '';
    return name.isEmpty ? quran.getSurahNameEnglish(surah) : name;
  }
  return QuranSettingsCubit.getSurahNameInTranslation(
    surah,
    settings.state.selectedTranslation,
  );
}

/// The one who is heard, who may no longer be the one selected.
String playerReciterName(BuildContext context, String? id) {
  final selected = context.watch<QuranSettingsCubit?>()?.state.selectedReciter;
  if (selected != null && selected.id == id) return selected.name;
  if (context.watch<ReciterCubit?>()?.state case ReciterLoaded(
    :final reciters,
  )) {
    for (final reciter in reciters) {
      if (reciter.id == id) return reciter.name;
    }
  }
  if (id == null || id == imamSarrId || isWolofArchive(id)) return 'Imam Sarr';
  return [
    for (final word in id.split(RegExp(r'[_\-\s]+')))
      if (word.isNotEmpty) word[0].toUpperCase() + word.substring(1),
  ].join(' ');
}

/// « Verset 5 sur 7 », or nothing while no verse is known.
String? playerVerseLabel(BuildContext context, SurahMiniPlayerState state) {
  final verse = state.verseNumber;
  final surah = state.surahNumber;
  if (verse == null || surah == null) return null;
  final localizations = AppLocalizations.of(context)!;
  return verse == 0
      ? localizations.surahIntroduction
      : localizations.verseOfCount(verse, quran.getVerseCount(surah));
}

/// The Arabic name of the surah. Long names shrink.
class PlayerArabicName extends StatelessWidget {
  const PlayerArabicName({super.key, required this.surah, required this.size});

  final int? surah;
  final double size;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      surah == null ? '' : quran.getSurahNameArabic(surah!),
      textDirection: TextDirection.rtl,
      textScaler: TextScaler.noScaling,
      locale: const Locale('ar'),
      style: TextStyle(
        fontFamily: 'Hafs',
        fontSize: size,
        height: 1.25,
        color: homeHeroGold,
      ),
    ),
  );
}

/// The bar that moves in the surah, with the times at its ends or under it.
/// Players read from left to right in every language, like their arrows.
class PlayerSeekBar extends StatelessWidget {
  const PlayerSeekBar({
    super.key,
    required this.state,
    required this.colors,
    this.timesBelow = false,
  });

  final SurahMiniPlayerState state;
  final PlayerColors colors;
  final bool timesBelow;

  @override
  Widget build(BuildContext context) {
    final total = state.duration?.inMilliseconds ?? 0;
    final canSeek = state.isSeekReady && total > 0;
    final style = TextStyle(
      color: colors.content,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final position = Text(
      state.isSeekReady || state.position > Duration.zero
          ? _time(state.position)
          : '--:--',
      style: style,
    );
    final length = Text(
      state.isSeekReady ? _time(state.duration ?? Duration.zero) : '--:--',
      style: style,
    );
    final bar = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 5,
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 8,
          disabledThumbRadius: 6,
          elevation: 0,
          pressedElevation: 0,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
        activeTrackColor: colors.gold,
        inactiveTrackColor: colors.track,
        thumbColor: colors.gold,
        overlayColor: colors.gold.withValues(alpha: 0.18),
        disabledActiveTrackColor: colors.track,
        disabledInactiveTrackColor: colors.track,
        disabledThumbColor: Color.lerp(colors.background, Colors.white, 0.5),
      ),
      child: SizedBox(
        height: 44,
        child: Slider(
          padding: EdgeInsets.symmetric(horizontal: timesBelow ? 0 : 12),
          value: state.position.inMilliseconds
              .clamp(0, total > 0 ? total : 0)
              .toDouble(),
          max: total <= 0 ? 1 : total.toDouble(),
          onChanged: !canSeek
              ? null
              : (value) => context.read<SurahMiniPlayerCubit>().seek(
                  Duration(milliseconds: value.round()),
                ),
        ),
      ),
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: timesBelow
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                bar,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [position, length],
                ),
              ],
            )
          : Row(
              children: [
                position,
                Expanded(child: bar),
                length,
              ],
            ),
    );
  }

  static String _time(Duration duration) {
    String two(int value) => '$value'.padLeft(2, '0');
    return [
      if (duration.inHours > 0) two(duration.inHours),
      two(duration.inMinutes.remainder(60)),
      two(duration.inSeconds.remainder(60)),
    ].join(':');
  }
}

/// The surah before, ten seconds back, play, ten seconds on, the next surah.
class PlayerTransport extends StatelessWidget {
  const PlayerTransport({
    super.key,
    required this.state,
    required this.colors,
    required this.playSize,
  });

  final SurahMiniPlayerState state;
  final PlayerColors colors;
  final double playSize;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SurahMiniPlayerCubit>();
    final localizations = AppLocalizations.of(context)!;

    Widget button(
      IconData icon,
      String tooltip,
      double size,
      VoidCallback? onPressed,
    ) => IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      iconSize: size,
      color: colors.content,
      disabledColor: colors.disabled,
      icon: Icon(icon),
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          button(
            Icons.skip_previous_rounded,
            localizations.previousSurah,
            34,
            state.canGoPrevious ? cubit.playPreviousSurah : null,
          ),
          button(
            Icons.replay_10_rounded,
            localizations.rewind10s,
            30,
            state.isSeekReady ? () => cubit.seekBySeconds(-10) : null,
          ),
          PlayerPlayButton(
            isPlaying: isHeard(state),
            size: playSize,
            colors: colors,
          ),
          button(
            Icons.forward_10_rounded,
            localizations.forward10s,
            30,
            state.isSeekReady ? () => cubit.seekBySeconds(10) : null,
          ),
          button(
            Icons.skip_next_rounded,
            localizations.nextSurah,
            34,
            state.canGoNext ? cubit.playNextSurah : null,
          ),
        ],
      ),
    );
  }
}

/// A white disc, on the green of the player.
class PlayerPlayButton extends StatelessWidget {
  const PlayerPlayButton({
    super.key,
    required this.isPlaying,
    required this.size,
    required this.colors,
    this.discSize,
  });

  final bool isPlaying;

  /// What answers to the finger.
  final double size;

  /// What is seen of it: all of it, unless told otherwise.
  final double? discSize;
  final PlayerColors colors;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final label = isPlaying
        ? localizations.pauseSurah
        : localizations.playSurah;
    final disc = discSize ?? size;
    return Tooltip(
      message: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
          onTap: context.read<SurahMiniPlayerCubit>().togglePlayPause,
          radius: size / 2,
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: Container(
                width: disc,
                height: disc,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: disc * 0.6,
                  color: colors.deep,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What is heard and what comes after, side by side.
class PlayerOptions extends StatelessWidget {
  const PlayerOptions({super.key, required this.state, required this.colors});

  final SurahMiniPlayerState state;
  final PlayerColors colors;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final reciter = context.watch<QuranSettingsCubit?>()?.state.selectedReciter;
    final (icon, label, tooltip) = switch (state.playbackMode) {
      PlaybackMode.off => (
        Icons.repeat_rounded,
        localizations.playbackModeOffShort,
        localizations.playbackModeOff,
      ),
      PlaybackMode.repeatOne => (
        Icons.repeat_one_rounded,
        localizations.playbackModeRepeatOneShort,
        localizations.playbackModeRepeatOne,
      ),
      PlaybackMode.repeatAll => (
        Icons.repeat_rounded,
        localizations.playbackModeRepeatAllShort,
        localizations.playbackModeRepeatAll,
      ),
      PlaybackMode.shuffle => (
        Icons.shuffle_rounded,
        localizations.playbackModeShuffleShort,
        localizations.playbackModeShuffle,
      ),
    };
    return Row(
      spacing: 10,
      children: [
        // Nothing to choose with a reciter who is heard in one way only.
        if (reciter != null &&
            reciter.id == state.reciterId &&
            reciter.modes.length > 1)
          Expanded(
            child: _OptionButton(
              icon: Icons.swap_horiz_rounded,
              label: audioModeLabel(localizations, reciter.id, state.mode),
              tooltip: localizations.changeAudioContent,
              colors: colors,
              onPressed: () => _switchContent(context, reciter),
            ),
          ),
        Expanded(
          child: _OptionButton(
            icon: icon,
            label: label,
            tooltip: tooltip,
            colors: colors,
            isOff: state.playbackMode == PlaybackMode.off,
            onPressed: context.read<SurahMiniPlayerCubit>().cyclePlaybackMode,
          ),
        ),
      ],
    );
  }

  /// Goes from « Coran et wolof » to « Coran seul », for instance, and back.
  /// It changes the setting of the reciter itself: a choice for this time only
  /// would contradict the list of reciters.
  Future<void> _switchContent(BuildContext context, Reciter reciter) async {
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
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.colors,
    required this.onPressed,
    this.isOff = false,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final PlayerColors colors;
  final VoidCallback onPressed;
  final bool isOff;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: isOff ? colors.muted : colors.content,
        backgroundColor: colors.button,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      // Large text shrinks to the button rather than being cut.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 9,
          children: [
            Icon(icon, size: 20),
            Text(
              label,
              maxLines: 1,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}
