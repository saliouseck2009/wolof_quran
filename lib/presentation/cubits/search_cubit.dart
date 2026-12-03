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

  /// The surah the query names ("kahf"), shown above the verses that
  /// contain the words. A query naming a verse ("2:255") gives that verse as
  /// the only result instead.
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

/// A shortcut to the surah a query names ("kahf", "18"), with a button to
/// pick the verse.
class SearchReference extends Equatable {
  final int surahNumber;
  final String surahName;
  final String surahNameTranslated;

  const SearchReference({
    required this.surahNumber,
    required this.surahName,
    required this.surahNameTranslated,
  });

  @override
  List<Object?> get props => [surahNumber, surahName, surahNameTranslated];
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

  String translatedName(int surah) =>
      QuranSettingsCubit.getSurahNameInTranslation(surah, currentTranslation);
  final parsed = VerseReference.parse(
    normalizedQuery,
    translationName: translatedName,
  );

  // "114:2" or "baqara 255": that verse, shown like any search result.
  if (parsed?.verseNumber != null) {
    return SearchLoaded(
      results: [
        _result(parsed!.surahNumber, parsed.verseNumber!, currentTranslation),
      ],
      totalOccurrences: 0,
      searchQuery: normalizedQuery,
      translationSource: translationSource,
    );
  }
  final reference = parsed == null
      ? null
      : SearchReference(
          surahNumber: parsed.surahNumber,
          surahName: quran.getSurahName(parsed.surahNumber),
          surahNameTranslated: translatedName(parsed.surahNumber),
        );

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
      results.add(
        _result(
          result['surah'] as int,
          result['verse'] as int,
          currentTranslation,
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

SearchResult _result(int surah, int verse, quran.Translation translation) {
  String text = '';
  try {
    text = quran.getVerseTranslation(surah, verse, translation: translation);
  } catch (_) {
    text = '';
  }
  return SearchResult(
    surahNumber: surah,
    verseNumber: verse,
    arabicText: quran.getVerse(surah, verse),
    translation: text,
    surahName: quran.getSurahName(surah),
  );
}
