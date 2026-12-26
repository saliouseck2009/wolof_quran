import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../domain/entities/corrected_surah_audio.dart';
import '../../l10n/generated/app_localizations.dart';
import '../utils/home_card_colors.dart';

/// Says that the audio of downloaded surahs was corrected, and offers to
/// download it again. Nothing starts without a tap.
class CorrectedAudioBanner extends StatelessWidget {
  /// Not empty.
  final List<CorrectedSurahAudio> corrections;
  final VoidCallback onUpdate;
  final VoidCallback onLater;

  const CorrectedAudioBanner({
    super.key,
    required this.corrections,
    required this.onUpdate,
    required this.onLater,
  });

  static const int _maxNames = 3;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = homeAccentColor(colorScheme);
    final megabytes = corrections.fold(0, (sum, item) => sum + item.megabytes);

    // Its own Material: the audio page has no Scaffold to give the texts a
    // style and the buttons a surface for their ripple.
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      child: Material(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.sync_rounded, size: 20, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      localizations.correctedAudioTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(_message(context, localizations)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton(
                    onPressed: onUpdate,
                    child: Text(
                      localizations.updateAudio(megabytes),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  TextButton(
                    onPressed: onLater,
                    style: TextButton.styleFrom(foregroundColor: accent),
                    child: Text(localizations.later),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _message(BuildContext context, AppLocalizations localizations) {
    final names = [
      for (final correction in corrections)
        correctedSurahName(context, correction.surahNumber),
    ];
    if (names.length == 1) return localizations.correctedAudioOne(names.single);

    final comma = _isArabic(context) ? '، ' : ', ';
    if (names.length > _maxNames) {
      return localizations.correctedAudioMore(
        names.take(_maxNames).join(comma),
        names.length - _maxNames,
      );
    }
    return localizations.correctedAudioSeveral(
      localizations.correctedAudioLastTwo(
        names.take(names.length - 1).join(comma),
        names.last,
      ),
    );
  }
}

/// Under a surah of the list whose audio was corrected.
class CorrectedAudioMark extends StatelessWidget {
  final CorrectedSurahAudio correction;
  final VoidCallback onUpdate;

  const CorrectedAudioMark({
    super.key,
    required this.correction,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onUpdate,
      icon: const Icon(Icons.sync_rounded, size: 16),
      label: Text(
        AppLocalizations.of(context)!.correctedAudioMark(correction.megabytes),
      ),
      style: TextButton.styleFrom(
        foregroundColor: homeAccentColor(Theme.of(context).colorScheme),
        padding: EdgeInsets.zero,
        alignment: AlignmentDirectional.centerStart,
        textStyle: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// The Arabic name in Latin letters. Its meaning (« Le créateur », "Mary")
/// would be misread in a sentence about something being corrected.
String correctedSurahName(BuildContext context, int surahNumber) =>
    _isArabic(context)
    ? quran.getSurahNameArabic(surahNumber)
    : quran.getSurahName(surahNumber);

bool _isArabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';
