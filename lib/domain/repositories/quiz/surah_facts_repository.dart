import '../../entities/quiz/surah_facts_catalog.dart';

abstract class SurahFactsRepository {
  /// Null when the `sourates` pack is not installed.
  Future<SurahFactsCatalog?> catalog();
}
