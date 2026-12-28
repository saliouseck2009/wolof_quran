import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/audio_availability_cubit.dart';
import '../../cubits/quran_settings_cubit.dart';
import '../settings/settings_choice_menu_item.dart';
import '../settings/kept_audio_settings_item.dart';
import '../settings/kept_recitations_settings_item.dart';
import '../settings/mobile_data_settings_item.dart';
import '../settings/settings_menu_item.dart';

class QuranSettingsMenu extends StatelessWidget {
  final QuranSettingsState state;
  final AppLocalizations localizations;
  final ValueChanged<TranslationOption> onTranslationSelected;
  final VoidCallback onFontSizeTap;
  final VoidCallback onRecitersTap;
  final VoidCallback onReadingTrackingTap;

  const QuranSettingsMenu({
    super.key,
    required this.state,
    required this.localizations,
    required this.onTranslationSelected,
    required this.onFontSizeTap,
    required this.onRecitersTap,
    required this.onReadingTrackingTap,
  });

  @override
  Widget build(BuildContext context) {
    final currentTranslationOption = QuranSettingsCubit.getTranslationOption(
      state.selectedTranslation,
    );
    final currentTranslationValue =
        currentTranslationOption?.displayName ?? localizations.unknown;

    return Column(
      children: [
        SettingsChoiceMenuItem<TranslationOption>(
          icon: Icons.translate,
          title: localizations.translationSettings,
          subtitle: localizations.currentTranslation,
          value: currentTranslationValue,
          selected:
              currentTranslationOption ??
              QuranSettingsCubit.availableTranslations.first,
          choices: [
            for (final option in QuranSettingsCubit.availableTranslations)
              SettingsChoice(value: option, label: option.displayName),
          ],
          onSelected: onTranslationSelected,
          // Twelve long names: the menu takes the row width and scrolls.
          fullWidthMenu: true,
        ),
        const SizedBox(height: 16),
        SettingsMenuItem(
          icon: Icons.format_size,
          title: localizations.fontSettings,
          subtitle: localizations.ayahFontSize,
          value: '${state.ayahFontSize.toInt()}pt',
          onTap: onFontSizeTap,
        ),
        const SizedBox(height: 16),
        SettingsMenuItem(
          icon: Icons.timer_outlined,
          title: localizations.readingTrackingSettings,
          subtitle: localizations.readingTrackingSubtitle,
          value: state.autoTrackingEnabled
              ? localizations.secondsShort(state.autoTrackingThresholdSeconds)
              : localizations.disabled,
          onTap: onReadingTrackingTap,
        ),
        const SizedBox(height: 16),
        BlocBuilder<AudioAvailabilityCubit, AudioAvailabilityState>(
          builder: (context, availabilityState) {
            final selectedReciterId = state.selectedReciter?.id;
            final unreadCount = selectedReciterId == null
                ? 0
                : availabilityState.unreadCountForReciter(selectedReciterId);

            return Stack(
              clipBehavior: Clip.none,
              children: [
                SettingsMenuItem(
                  icon: Icons.volume_up,
                  title: localizations.audioAndReciters,
                  subtitle: localizations.manageRecitersAndDownloadAudio,
                  value: localizations.viewAvailableReciters,
                  onTap: onRecitersTap,
                  showArrow: true,
                ),
                if (unreadCount > 0)
                  Positioned(
                    top: -8,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        localizations.newAudioBadge(unreadCount),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (MobileDataSettingsItem.isAvailable) ...[
          const SizedBox(height: 16),
          const MobileDataSettingsItem(),
        ],
        if (KeptAudioSettingsItem.isAvailable) ...[
          const SizedBox(height: 16),
          const KeptAudioSettingsItem(),
        ],
        if (KeptRecitationsSettingsItem.isAvailable) ...[
          const SizedBox(height: 16),
          const KeptRecitationsSettingsItem(),
        ],
      ],
    );
  }
}
