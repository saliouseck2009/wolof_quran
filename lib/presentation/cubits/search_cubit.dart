import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:quran/quran.dart' as quran;
import '../../core/helpers/verse_reference.dart';
import './quran_settings_cubit.dart';

// Search States
abstract class SearchState extends Equatable {
  const SearchState();

  @override
  List<Object?> get props => [];
}

class SearchInitial extends SearchState {}

class SearchLoading extends SearchState {}

class SearchLoaded extends SearchState {
  final List<SearchResult> results;
  final int totalOccurrences;
  final String searchQuery;
  final String translationSource;

  /// The surah, or the verse, the query names ("2:255", "baqara 255"), shown
  /// above the verses that contain the words.
  final SearchReference? reference;

  const SearchLoaded({
    required this.results,
    required this.totalOccurrences,
    required this.searchQuery,
    required this.translationSource,
    this.reference,
  });

  @override
  List<Object?> get props => [
    results,
    totalOccurrences,
    searchQuery,
    translationSource,
    reference,
  ];
}

/// A shortcut to the surah or the verse the query names.
class SearchReference extends Equatable {
  final int surahNumber;
  final int? verseNumber;
  final String surahName;
  final String surahNameTranslated;

  /// The verse in the reading translation, when a verse was named.
  final String? translation;

  const SearchReference({
    required this.surahNumber,
    required this.verseNumber,
    required this.surahName,
    required this.surahNameTranslated,
    this.translation,
  });

  @override
  List<Object?> get props => [
    surahNumber,
    verseNumber,
    surahName,
    surahNameTranslated,
    translation,
  ];
}

class SearchError extends SearchState {
  final String message;

  const SearchError({required this.message});

  @override
  List<Object?> get props => [message];
}

// Search Result Model
class SearchResult extends Equatable {
  final int surahNumber;
  final int verseNumber;
  final String arabicText;
  final String translation;
  final String surahName;

  const SearchResult({
    required this.surahNumber,
    required this.verseNumber,
    required this.arabicText,
    required this.translation,
    required this.surahName,
  });

  @override
  List<Object?> get props => [
    surahNumber,
    verseNumber,
    arabicText,
    translation,
    surahName,
  ];
}

// Search Cubit
class SearchCubit extends Cubit<SearchState> {
  SearchCubit() : super(SearchInitial());

  int _request = 0;

  void searchWords(String query) async {
    final request = ++_request;
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) {
      emit(SearchInitial());
      return;
    }

    emit(SearchLoading());

    try {
      // Get current translation from settings
      final currentTranslation =
          await QuranSettingsCubit.getCurrentTranslation();
      final translationOption = QuranSettingsCubit.getTranslationOption(
        currentTranslation,
      );
      final translationSource =
          translationOption?.language.toLowerCase() ?? 'french';

      final result = await compute(_search, (
        normalizedQuery,
        currentTranslation,
        translationSource,
      ));
      if (!isClosed && request == _request) emit(result);
    } catch (e) {
      if (isClosed || request != _request) return;
      emit(SearchError(message: 'Failed to search: ${e.toString()}'));
    }
  }

  void clearSearch() {
    _request++;
    emit(SearchInitial());
  }
}

SearchLoaded _search((String, quran.Translation, String) input) {
  final (normalizedQuery, currentTranslation, translationSource) = input;
  List<SearchResult> results = [];
  int totalOccurrences = 0;
  final reference = _reference(normalizedQuery, currentTranslation);

  // First, search the full phrase exactly as typed by the user.
  var searchResults = quran.searchWordsInTranslation([
    normalizedQuery,
  ], translation: currentTranslation);

  // If no phrase match, fallback to word-by-word search.
  if ((searchResults['occurences'] as int? ?? 0) == 0) {
    final words = normalizedQuery
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    searchResults = quran.searchWordsInTranslation(
      words,
      translation: currentTranslation,
    );
  }

  if (searchResults.containsKey('result')) {
    final resultList = searchResults['result'] as List;
    totalOccurrences = searchResults['occurences'] as int? ?? 0;

    for (var result in resultList) {
      final surahNumber = result['surah'] as int;
      final verseNumber = result['verse'] as int;
      final arabicText = quran.getVerse(surahNumber, verseNumber);
      final surahName = quran.getSurahName(surahNumber);

      // Get translation for display
      String translation = '';
      try {
        translation = quran.getVerseTranslation(
          surahNumber,
          verseNumber,
          translation: currentTranslation,
        );
      } catch (e) {
        translation = ''; // Fallback to empty if translation fails
      }

      results.add(
        SearchResult(
          surahNumber: surahNumber,
          verseNumber: verseNumber,
          arabicText: arabicText,
          translation: translation,
          surahName: surahName,
        ),
      );
    }
  }

  return SearchLoaded(
    results: results,
    totalOccurrences: totalOccurrences,
    searchQuery: normalizedQuery,
    translationSource: translationSource,
    reference: reference,
  );
}

SearchReference? _reference(String query, quran.Translation translation) {
  String translatedName(int surah) =>
      QuranSettingsCubit.getSurahNameInTranslation(surah, translation);

  final reference = VerseReference.parse(
    query,
    translationName: translatedName,
  );
  if (reference == null) return null;

  final surah = reference.surahNumber;
  final verse = reference.verseNumber;
  String? verseTranslation;
  if (verse != null) {
    try {
      verseTranslation = quran.getVerseTranslation(
        surah,
        verse,
        translation: translation,
      );
    } catch (_) {
      verseTranslation = null;
    }
  }
  return SearchReference(
    surahNumber: surah,
    verseNumber: verse,
    surahName: quran.getSurahName(surah),
    surahNameTranslated: translatedName(surah),
    translation: verseTranslation,
  );
}
