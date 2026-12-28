import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quran/quran.dart' as quran;
import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/reciter.dart';
import '../../domain/repositories/reciter_repository.dart';

// Single State class with default values
class QuranSettingsState {
  final quran.Translation selectedTranslation;
  final Reciter? selectedReciter;

  /// What is heard of each reciter, in every player of the app.
  final Map<String, AudioMode> audioModes;

  /// The name of the reciter who had been chosen, and was taken out of the
  /// catalogue. Set once, for the message.
  final String? withdrawnReciter;
  final double ayahFontSize;

  /// Whether mushaf pages are validated in the followed goal after staying
  /// on them for [autoTrackingThresholdSeconds].
  final bool autoTrackingEnabled;
  final int autoTrackingThresholdSeconds;

  /// Whether reading reminders may be scheduled at all (the notification
  /// permission was granted when this was turned on).
  final bool remindersEnabled;

  const QuranSettingsState({
    this.selectedTranslation = quran.Translation.frHamidullah,
    this.selectedReciter,
    this.audioModes = const {},
    this.withdrawnReciter,
    this.ayahFontSize = 28.0,
    this.autoTrackingEnabled = true,
    this.autoTrackingThresholdSeconds =
        QuranSettingsCubit.defaultAutoTrackingThresholdSeconds,
    this.remindersEnabled = false,
  });

  AudioMode audioModeOf(String? reciterId) =>
      audioModes[reciterId] ??
      (reciterId == wolofArchiveId
          ? AudioMode.wolofOnly
          : AudioMode.arabicAndWolof);

  /// The recordings of Imam Sarr that are offered: with the Arabic, or his
  /// Wolof alone.
  String get imamId =>
      !audioModes.containsKey(imamSarrId) &&
          audioModes.containsKey(wolofArchiveId)
      ? wolofArchiveId
      : imamSarrId;

  /// What is heard of the selected reciter.
  AudioMode get audioMode => audioModeOf(selectedReciter?.id);

  /// Whether this reciter is heard with the Wolof of Imam Sarr, which is
  /// another download.
  bool needsWolofOf(String reciterId) =>
      needsWolofArchive(reciterId, audioModeOf(reciterId));

  /// Whether a download of this reciter also takes the Wolof of Imam Sarr,
  /// however he is heard: both are shown as one download.
  bool downloadsWolofOf(String reciterId) => hasWolofApart(reciterId);

  Duration get autoTrackingThreshold =>
      Duration(seconds: autoTrackingThresholdSeconds);

  QuranSettingsState copyWith({
    quran.Translation? selectedTranslation,
    Reciter? selectedReciter,
    Map<String, AudioMode>? audioModes,
    String? withdrawnReciter,
    double? ayahFontSize,
    bool? autoTrackingEnabled,
    int? autoTrackingThresholdSeconds,
    bool? remindersEnabled,
  }) {
    return QuranSettingsState(
      selectedTranslation: selectedTranslation ?? this.selectedTranslation,
      selectedReciter: selectedReciter ?? this.selectedReciter,
      audioModes: audioModes ?? this.audioModes,
      withdrawnReciter: withdrawnReciter,
      ayahFontSize: ayahFontSize ?? this.ayahFontSize,
      autoTrackingEnabled: autoTrackingEnabled ?? this.autoTrackingEnabled,
      autoTrackingThresholdSeconds:
          autoTrackingThresholdSeconds ?? this.autoTrackingThresholdSeconds,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    );
  }
}

// Available translations with their display names
class TranslationOption {
  final quran.Translation translation;
  final String displayName;
  final String language;

  const TranslationOption({
    required this.translation,
    required this.displayName,
    required this.language,
  });
}

// Cubit
class QuranSettingsCubit extends Cubit<QuranSettingsState> {
  static const String _translationKey = 'selected_quran_translation';
  static const String _reciterKey = 'selected_reciter_id';
  static const String _ayahFontSizeKey = 'ayah_font_size';
  static const String _autoTrackingEnabledKey = 'reading_auto_tracking_enabled';
  static const String _autoTrackingThresholdKey =
      'reading_auto_tracking_threshold_seconds';
  static const String _remindersEnabledKey = 'reading_reminders_enabled';

  // Font size constraints
  static const double minFontSize = 16.0;
  static const double maxFontSize = 40.0;
  static const double defaultFontSize = 28.0;

  // Reading tracking: seconds a page must stay open to count as read
  static const int defaultAutoTrackingThresholdSeconds = 30;
  static const List<int> autoTrackingThresholdOptions = [30, 45, 60];

  /// Keeps the reciter and what is heard of each one.
  final ReciterRepository? _reciters;

  QuranSettingsCubit({ReciterRepository? reciterRepository})
    : _reciters = reciterRepository,
      super(const QuranSettingsState());

  // Getter for easy access to config items directly from context.read<QuranSettingsCubit>().configItem
  // However, users can also just use state.selectedTranslation since state is always available and has defaults.
  quran.Translation get currentTranslation => state.selectedTranslation;
  Reciter? get currentReciter => state.selectedReciter;
  double get currentAyahFontSize => state.ayahFontSize;

  // Available translations based on the README
  static const List<TranslationOption> availableTranslations = [
    TranslationOption(
      translation: quran.Translation.frHamidullah,
      displayName: 'Français (Muhammad Hamidullah)',
      language: 'Français',
    ),
    TranslationOption(
      translation: quran.Translation.enSaheeh,
      displayName: 'English (Saheeh International)',
      language: 'English',
    ),
    TranslationOption(
      translation: quran.Translation.enClearQuran,
      displayName: 'English (Clear Quran)',
      language: 'English',
    ),
    TranslationOption(
      translation: quran.Translation.trSaheeh,
      displayName: 'Türkçe',
      language: 'Turkish',
    ),
    TranslationOption(
      translation: quran.Translation.mlAbdulHameed,
      displayName: 'മലയാളം (Malayalam)',
      language: 'Malayalam',
    ),
    TranslationOption(
      translation: quran.Translation.faHusseinDari,
      displayName: 'فارسی (Farsi)',
      language: 'Farsi',
    ),
    TranslationOption(
      translation: quran.Translation.portuguese,
      displayName: 'Português',
      language: 'Portuguese',
    ),
    TranslationOption(
      translation: quran.Translation.itPiccardo,
      displayName: 'Italiano',
      language: 'Italian',
    ),
    TranslationOption(
      translation: quran.Translation.nlSiregar,
      displayName: 'Nederlands',
      language: 'Dutch',
    ),

    TranslationOption(
      translation: quran.Translation.ruKuliev,
      displayName: 'Русский',
      language: 'Russian',
    ),
    TranslationOption(
      translation: quran.Translation.bengali,
      displayName: 'বাংলা (Bengali)',
      language: 'Bengali',
    ),
    TranslationOption(
      translation: quran.Translation.chinese,
      displayName: '中文 (Chinese)',
      language: 'Chinese',
    ),
    TranslationOption(
      translation: quran.Translation.spanish,
      displayName: 'Español',
      language: 'Spanish',
    ),
    TranslationOption(
      translation: quran.Translation.urdu,
      displayName: 'اردو (Urdu)',
      language: 'Urdu',
    ),
    TranslationOption(
      translation: quran.Translation.indonesian,
      displayName: 'Bahasa Indonesia',
      language: 'Indonesian',
    ),
  ];

  void loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load Translation
      final translationIndex = prefs.getInt(_translationKey);
      quran.Translation selectedTranslation = quran.Translation.frHamidullah;

      if (translationIndex != null &&
          translationIndex < availableTranslations.length) {
        selectedTranslation =
            availableTranslations[translationIndex].translation;
      }

      // Load font size
      final savedFontSize =
          prefs.getDouble(_ayahFontSizeKey) ?? defaultFontSize;
      final ayahFontSize = savedFontSize.clamp(minFontSize, maxFontSize);

      // Load reading tracking
      final autoTrackingEnabled =
          prefs.getBool(_autoTrackingEnabledKey) ?? true;
      final savedThreshold = prefs.getInt(_autoTrackingThresholdKey);
      final autoTrackingThresholdSeconds =
          savedThreshold != null && savedThreshold > 0
          ? savedThreshold
          : defaultAutoTrackingThresholdSeconds;

      emit(
        state.copyWith(
          selectedTranslation: selectedTranslation,
          ayahFontSize: ayahFontSize,
          autoTrackingEnabled: autoTrackingEnabled,
          autoTrackingThresholdSeconds: autoTrackingThresholdSeconds,
          remindersEnabled: prefs.getBool(_remindersEnabledKey) ?? false,
          // selectedReciter not set here, waiting for loadReciterFromPrefs
        ),
      );
    } catch (e) {
      // The default state values stay.
    }
  }

  /// A choice of the person: from now on, it is the setting.
  void updateReciter(Reciter reciter) async {
    try {
      final repository = _reciters;
      if (repository != null) {
        await repository.setSelectedReciter(reciter.id);
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_reciterKey, reciter.id);
      }
      emit(state.copyWith(selectedReciter: reciter));
    } catch (e) {
      // Handle error
    }
  }

  /// The players follow by themselves, see [QuranSettingsState.audioModes].
  Future<void> updateAudioMode(Reciter reciter, AudioMode mode) async {
    try {
      await _reciters?.setMode(reciter.id, mode);
      emit(state.copyWith(audioModes: {...state.audioModes, reciter.id: mode}));
    } catch (e) {
      // Handle error
    }
  }

  /// Shows the reciter of the settings, or the one offered at first. Only a
  /// choice or a download writes him down.
  void loadReciterFromPrefs(List<Reciter> availableReciters) async {
    if (availableReciters.isEmpty) return;
    try {
      final repository = _reciters;
      String? withdrawn;
      String? selectedId;
      var modes = state.audioModes;
      if (repository != null) {
        withdrawn = await repository.takeWithdrawnSelection();
        selectedId = (await repository.getSelectedReciter())?.id;
        modes = {
          for (final reciter in availableReciters)
            reciter.id: await repository.modeOf(reciter.id),
        };
        if (mapEquals(modes, state.audioModes)) modes = state.audioModes;
      } else {
        final prefs = await SharedPreferences.getInstance();
        selectedId = prefs.getString(_reciterKey);
      }
      if (isClosed) return;
      Reciter? byId(String? id) =>
          availableReciters.where((reciter) => reciter.id == id).firstOrNull;
      emit(
        state.copyWith(
          selectedReciter:
              byId(selectedId) ?? byId(imamSarrId) ?? availableReciters.first,
          audioModes: modes,
          withdrawnReciter: withdrawn,
        ),
      );
    } catch (e) {
      // Handle error
    }
  }

  void updateTranslation(quran.Translation translation) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final index = availableTranslations.indexWhere(
        (option) => option.translation == translation,
      );
      if (index != -1) {
        await prefs.setInt(_translationKey, index);
        emit(state.copyWith(selectedTranslation: translation));
      }
    } catch (e) {
      // Handle error
    }
  }

  void updateAyahFontSize(double fontSize) async {
    try {
      final clampedFontSize = fontSize.clamp(minFontSize, maxFontSize);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_ayahFontSizeKey, clampedFontSize);
      emit(state.copyWith(ayahFontSize: clampedFontSize));
    } catch (e) {
      // Handle error
    }
  }

  void updateAutoTrackingEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_autoTrackingEnabledKey, enabled);
      emit(state.copyWith(autoTrackingEnabled: enabled));
    } catch (e) {
      // Handle error
    }
  }

  void updateRemindersEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_remindersEnabledKey, enabled);
      emit(state.copyWith(remindersEnabled: enabled));
    } catch (e) {
      // Handle error
    }
  }

  void updateAutoTrackingThreshold(int seconds) async {
    if (seconds <= 0) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_autoTrackingThresholdKey, seconds);
      emit(state.copyWith(autoTrackingThresholdSeconds: seconds));
    } catch (e) {
      // Handle error
    }
  }

  static TranslationOption? getTranslationOption(
    quran.Translation translation,
  ) {
    try {
      return availableTranslations.firstWhere(
        (option) => option.translation == translation,
      );
    } catch (e) {
      return null;
    }
  }

  static String getSurahNameInTranslation(
    int surahNumber,
    quran.Translation translation,
  ) {
    switch (translation) {
      case quran.Translation.frHamidullah:
        return quran.getSurahNameFrench(surahNumber);
      case quran.Translation.trSaheeh:
        return quran.getSurahNameTurkish(surahNumber);
      case quran.Translation.enSaheeh:
      case quran.Translation.enClearQuran:
      default:
        return quran.getSurahNameEnglish(surahNumber);
    }
  }

  static Future<quran.Translation> getCurrentTranslation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final translationIndex = prefs.getInt(_translationKey);
      if (translationIndex != null &&
          translationIndex < availableTranslations.length) {
        return availableTranslations[translationIndex].translation;
      } else {
        return quran.Translation.frHamidullah;
      }
    } catch (e) {
      return quran.Translation.frHamidullah;
    }
  }
}
