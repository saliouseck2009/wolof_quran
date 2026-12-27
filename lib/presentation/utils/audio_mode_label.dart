import '../../domain/entities/audio_mode.dart';
import '../../l10n/generated/app_localizations.dart';

/// What is heard, in the words of the reciter: the recordings of Imam Sarr are
/// « Arabe et wolof », another voice followed by his is « Coran et wolof ».
String audioModeLabel(
  AppLocalizations localizations,
  String? reciterId,
  AudioMode mode,
) => switch (mode) {
  AudioMode.wolofOnly => localizations.wolofOnly,
  AudioMode.arabicOnly => localizations.quranOnly,
  AudioMode.arabicAndWolof =>
    reciterId == null || reciterId == imamSarrId
        ? localizations.arabicAndWolof
        : localizations.quranAndWolof,
};

/// A sentence that says more than [audioModeLabel].
String audioModeDescription(
  AppLocalizations localizations,
  String reciterId,
  AudioMode mode,
) => switch (mode) {
  AudioMode.wolofOnly => localizations.wolofOnlyDescription,
  AudioMode.arabicOnly => localizations.quranOnlyDescription,
  AudioMode.arabicAndWolof =>
    reciterId == imamSarrId
        ? localizations.arabicAndWolofDescription
        : localizations.quranAndWolofDescription,
};
