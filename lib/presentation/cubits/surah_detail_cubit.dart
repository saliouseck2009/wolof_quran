import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import 'quran_settings_cubit.dart';

// Enum for display modes
enum AyahDisplayMode {
  both, // Show both Arabic and translation (current default)
  arabicOnly, // Show only Arabic text
  translationOnly, // Show only translation
}

// State classes
abstract class SurahDetailState {}

class SurahDetailInitial extends SurahDetailState {}

class SurahDetailLoading extends SurahDetailState {}

class SurahDetailLoaded extends SurahDetailState {
  final int surahNumber;
  final String surahNameArabic;
  final String surahNameEnglish;
  final String surahNameTranslated;
  final int versesCount;
  final List<AyahData> ayahs;
  final String translationSource;
  final AyahDisplayMode displayMode;

  SurahDetailLoaded({
    required this.surahNumber,
    required this.surahNameArabic,
    required this.surahNameEnglish,
    required this.surahNameTranslated,
    required this.versesCount,
    required this.ayahs,
    required this.translationSource,
    this.displayMode = AyahDisplayMode.both,
  });

  // Add copyWith method to support display mode changes
  SurahDetailLoaded copyWith({
    int? surahNumber,
    String? surahNameArabic,
    String? surahNameEnglish,
    String? surahNameTranslated,
    int? versesCount,
    List<AyahData>? ayahs,
    String? translationSource,
    AyahDisplayMode? displayMode,
  }) {
    return SurahDetailLoaded(
      surahNumber: surahNumber ?? this.surahNumber,
      surahNameArabic: surahNameArabic ?? this.surahNameArabic,
      surahNameEnglish: surahNameEnglish ?? this.surahNameEnglish,
      surahNameTranslated: surahNameTranslated ?? this.surahNameTranslated,
      versesCount: versesCount ?? this.versesCount,
      ayahs: ayahs ?? this.ayahs,
      translationSource: translationSource ?? this.translationSource,
      displayMode: displayMode ?? this.displayMode,
    );
  }
}

class SurahDetailError extends SurahDetailState {
  final String message;

  SurahDetailError(this.message);
}

// Data class for Ayah
class AyahData {
  final int verseNumber;
  final String arabicText;
  final String translation;

  AyahData({
    required this.verseNumber,
    required this.arabicText,
    required this.translation,
  });
}

// Cubit
class SurahDetailCubit extends Cubit<SurahDetailState> {
  SurahDetailCubit() : super(SurahDetailInitial());

  int _request = 0;

  void loadSurah(int surahNumber) async {
    final request = ++_request;
    try {
      emit(SurahDetailLoading());

      // Get selected translation from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final translationIndex = prefs.getInt('selected_quran_translation');

      quran.Translation selectedTranslation;
      if (translationIndex != null &&
          translationIndex < QuranSettingsCubit.availableTranslations.length) {
        selectedTranslation = QuranSettingsCubit
            .availableTranslations[translationIndex]
            .translation;
      } else {
        // Default to French for first-time users
        selectedTranslation = quran.Translation.frHamidullah;
      }

      final result = await compute(_readSurah, (
        surahNumber,
        selectedTranslation,
      ));
      if (!isClosed && request == _request) emit(result);
    } catch (e) {
      if (isClosed || request != _request) return;
      emit(SurahDetailError('Failed to load Surah: ${e.toString()}'));
    }
  }

  // Method to change display mode
  void changeDisplayMode(AyahDisplayMode displayMode) {
    final currentState = state;
    if (currentState is SurahDetailLoaded) {
      emit(currentState.copyWith(displayMode: displayMode));
    }
  }
}

SurahDetailLoaded _readSurah((int, quran.Translation) input) {
  final (surahNumber, selectedTranslation) = input;
  // Get Surah information
  final surahNameArabic = quran.getSurahNameArabic(surahNumber);
  final surahNameEnglish = quran.getSurahNameEnglish(surahNumber);
  final surahNameTranslated = QuranSettingsCubit.getSurahNameInTranslation(
    surahNumber,
    selectedTranslation,
  );
  final versesCount = quran.getVerseCount(surahNumber);

  // Load all verses
  final List<AyahData> ayahs = [];

  for (int i = 1; i <= versesCount; i++) {
    final arabicText = quran.getVerse(surahNumber, i, verseEndSymbol: false);
    final translation = quran.getVerseTranslation(
      surahNumber,
      i,
      translation: selectedTranslation,
    );

    ayahs.add(
      AyahData(
        verseNumber: i,
        arabicText: arabicText,
        translation: translation,
      ),
    );
  }

  // Get translation option for display name
  final translationOption = QuranSettingsCubit.getTranslationOption(
    selectedTranslation,
  );
  final translationSource =
      translationOption?.displayName ?? 'Unknown Translation';

  return SurahDetailLoaded(
    surahNumber: surahNumber,
    surahNameArabic: surahNameArabic,
    surahNameEnglish: surahNameEnglish,
    surahNameTranslated: surahNameTranslated,
    versesCount: versesCount,
    ayahs: ayahs,
    translationSource: translationSource,
  );
}
