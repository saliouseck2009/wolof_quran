import '../../entities/quiz/recits_catalog.dart';

abstract class RecitsRepository {
  /// The installed `recits` pack, withdrawals removed. Throws
  /// `QuizContentUnavailable` when it is not installed.
  Future<RecitsCatalog> catalog();
}
