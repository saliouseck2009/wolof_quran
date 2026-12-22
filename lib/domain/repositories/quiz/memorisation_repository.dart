import '../../entities/quiz/memorisation.dart';

/// The index of the verses for the memorisation game.
abstract class MemorisationRepository {
  /// Null when the `memorisation` pack is not installed.
  Future<MemoCatalog?> catalog();
}
