import '../entities/reciter.dart';

/// Repository interface for managing reciters
abstract class ReciterRepository {
  /// Get all available reciters
  Future<List<Reciter>> getReciters();

  /// Get a specific reciter by ID
  Future<Reciter?> getReciterById(String id);

  /// Get the currently selected reciter
  Future<Reciter?> getSelectedReciter();

  /// Set the selected reciter
  Future<void> setSelectedReciter(String reciterId);

  /// Whether this reciter is heard in Wolof only, by every player of the app
  Future<bool> isWolofOnly(String reciterId);

  /// Choose between Wolof only, and Arabic and Wolof, for this reciter
  Future<void> setWolofOnly(String reciterId, bool wolofOnly);
}
