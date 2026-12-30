import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/config/theme/readable_inks.dart';
import '../../../core/helpers/revelation_place_enum.dart';
import '../../../domain/usecases/get_downloaded_surahs_usecase.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';
import '../../blocs/surah_download_status_bloc.dart';
import '../../cubits/surah_detail_cubit.dart';
import 'surah_detail_play_button.dart';
import '../seasonal/night_sky.dart';

class SurahDetailAppBar extends StatelessWidget {
  final SurahDetailLoaded state;

  /// Opens the go-to-verse dialog: a field in the header while it is open,
  /// an icon in the bar once the header has scrolled away.
  final VoidCallback? onGoToVerse;
  final bool isCollapsed;

  /// Goes to the list of surahs; null on a surah opened from elsewhere.
  final VoidCallback? onShowSurahs;

  /// Called when the surah is played or resumed from the bar.
  final VoidCallback? onPlay;

  const SurahDetailAppBar({
    super.key,
    required this.state,
    this.onGoToVerse,
    this.onShowSurahs,
    this.onPlay,
    this.isCollapsed = false,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final revelationType = quran.getPlaceOfRevelation(state.surahNumber);

    return BlocProvider(
      create: (context) => SurahDownloadStatusBloc(
        getDownloadedSurahsUseCase: locator<GetDownloadedSurahsUseCase>(),
      ),
      child: SliverAppBar(
        expandedHeight: onGoToVerse == null ? 150 : 210,
        floating: false,
        pinned: true,
        centerTitle: false,
        titleSpacing: 0,
        elevation: 0,
        backgroundColor: colorScheme.brightness == Brightness.dark
            ? colorScheme.surface
            : colorScheme.primary,
        iconTheme: IconThemeData(color: colorScheme.onPrimary),
        title: Text(
          '${state.surahNumber} - ${state.surahNameTranslated}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: colorScheme.onPrimary,
            fontSize: 15,
          ),
        ),
        actions: [
          if (onShowSurahs != null)
            IconButton(
              tooltip: localizations.surahList,
              icon: Icon(
                Icons.format_list_bulleted_rounded,
                color: colorScheme.onPrimary,
              ),
              onPressed: onShowSurahs,
            ),
          if (onGoToVerse != null && isCollapsed)
            IconButton(
              tooltip: localizations.goToVerse,
              icon: Icon(Icons.move_down, color: colorScheme.onPrimary),
              onPressed: onGoToVerse,
            ),
          SurahPlayButton(
            surahNumber: state.surahNumber,
            surahName: state.surahNameTranslated,
            variant: SurahPlayButtonVariant.icon,
            onPlay: onPlay,
          ),
          PopupMenuButton<VoidCallback>(
            tooltip: localizations.displayAndSettings,
            icon: Icon(Icons.tune, color: colorScheme.onPrimary),
            color: colorScheme.surfaceContainer,
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (choose) => choose(),
            itemBuilder: (context) => [
              _buildModeItem(
                context: context,
                mode: AyahDisplayMode.both,
                icon: Icons.view_headline,
                label: localizations.arabicAndTranslation,
                currentMode: state.displayMode,
              ),
              _buildModeItem(
                context: context,
                mode: AyahDisplayMode.arabicOnly,
                icon: Icons.format_textdirection_r_to_l,
                label: localizations.arabicOnly,
                currentMode: state.displayMode,
              ),
              _buildModeItem(
                context: context,
                mode: AyahDisplayMode.translationOnly,
                icon: Icons.translate,
                label: localizations.translationOnly,
                currentMode: state.displayMode,
              ),
              const PopupMenuDivider(),
              _buildMenuItem(
                context: context,
                icon: Icons.settings_outlined,
                label: localizations.quranSettings,
                onChosen: () => _openSettings(context),
              ),
            ],
          ),
        ],
        flexibleSpace: FlexibleSpaceBar(
          titlePadding: EdgeInsets.zero,
          background: Container(
            decoration: seasonalSky(
              context,
              BoxDecoration(
                color: colorScheme.brightness == Brightness.dark
                    ? colorScheme.surface
                    : colorScheme.primary,
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                // The header keeps its height: large texts shrink into it.
                child: LayoutBuilder(
                  builder: (context, constraints) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      width: constraints.maxWidth,
                      child: SurahHeaderContent(
                        state: state,
                        localizations: localizations,
                        revelationType: revelationType,
                        onGoToVerse: onGoToVerse,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openSettings(BuildContext context) async {
    final result = await Navigator.pushNamed(context, '/quran-settings');
    if (result == true && context.mounted) {
      context.read<SurahDetailCubit>().loadSurah(state.surahNumber);
    }
  }

  PopupMenuItem<VoidCallback> _buildModeItem({
    required BuildContext context,
    required AyahDisplayMode mode,
    required IconData icon,
    required String label,
    required AyahDisplayMode currentMode,
  }) {
    final cubit = context.read<SurahDetailCubit>();
    return _buildMenuItem(
      context: context,
      icon: icon,
      label: label,
      isSelected: currentMode == mode,
      onChosen: () => cubit.changeDisplayMode(mode),
    );
  }

  PopupMenuItem<VoidCallback> _buildMenuItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onChosen,
    bool isSelected = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final backgroundColor = isDark
        ? colorScheme.surface
        : colorScheme.primary.withValues(alpha: 0.1);
    return PopupMenuItem<VoidCallback>(
      value: onChosen,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? backgroundColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected
                  ? colorScheme.primaryInk
                  : colorScheme.onSurface.withValues(alpha: 0.65),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? colorScheme.primaryInk
                      : colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  fontSize: 14,
                ),
              ),
            ),
            SizedBox(
              width: 20,
              child: isSelected
                  ? Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: colorScheme.primaryInk,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class SurahHeaderContent extends StatelessWidget {
  final SurahDetailLoaded state;
  final AppLocalizations localizations;
  final dynamic revelationType;
  final VoidCallback? onGoToVerse;

  const SurahHeaderContent({
    super.key,
    required this.state,
    required this.localizations,
    required this.revelationType,
    this.onGoToVerse,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          state.surahNameArabic,
          style: const TextStyle(
            fontFamily: 'Hafs',
            fontSize: 24,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
        ),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: SurahInfoChips(
            versesCount: state.versesCount,
            localizations: localizations,
            revelationType: revelationType,
          ),
        ),
        if (onGoToVerse != null) ...[
          const SizedBox(height: 14),
          _GoToVerseField(
            label: localizations.goToVerseHint(state.versesCount),
            onTap: onGoToVerse!,
          ),
        ],
      ],
    );
  }
}

class SurahInfoChips extends StatelessWidget {
  final int versesCount;
  final AppLocalizations localizations;
  final dynamic revelationType;

  const SurahInfoChips({
    super.key,
    required this.versesCount,
    required this.localizations,
    required this.revelationType,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SurahInfoChip(
          label: '$versesCount ${localizations.verses}',
          icon: Icons.format_list_numbered,
        ),
        const SizedBox(width: 12),
        SurahInfoChip(
          label: revelationType == RevelationPlaceEnum.meccan
              ? localizations.meccan
              : localizations.medinan,
          icon: revelationType == RevelationPlaceEnum.meccan
              ? Icons.location_on
              : Icons.location_city,
        ),
      ],
    );
  }
}

class SurahInfoChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const SurahInfoChip({super.key, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).colorScheme.brightness == Brightness.dark;
    final color = isDark
        ? Theme.of(context).colorScheme.onPrimary
        : Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w500,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// Looks like a search field so that it reads as "type a verse number here";
/// a tap opens the go-to-verse dialog.
class _GoToVerseField extends StatelessWidget {
  const _GoToVerseField({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final foreground = isDark ? colorScheme.onSurface : colorScheme.primary;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Material(
        color: isDark
            ? colorScheme.surfaceContainerHigh
            : colorScheme.onPrimary,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.search, size: 20, color: foreground),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Icon(Icons.move_down, size: 20, color: foreground),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
