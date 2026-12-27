import '../entities/audio_mode.dart';
import '../entities/reciter.dart';

/// Repository interface for managing reciters
abstract class ReciterRepository {
  /// Get all available reciters
  Future<List<Reciter>> getReciters();

  /// Get a specific reciter by ID
  Future<Reciter?> getReciterById(String id);

  /// The reciter chosen, else the one offered at first. Reading him never
  /// writes the setting.
  Future<Reciter?> getSelectedReciter();

  /// Set the selected reciter
  Future<void> setSelectedReciter(String reciterId);

  /// The name of the selected reciter if he was taken out of the catalogue.
  /// From then on, Imam Sarr is selected.
  Future<String?> takeWithdrawnSelection();

  /// The recordings of Imam Sarr that explain a verse to this person: with the
  /// Arabic, or his Wolof alone
  Future<String> imamId();

  /// What is heard of this reciter, in every player of the app
  Future<AudioMode> modeOf(String reciterId);

  /// Choose what is heard of this reciter
  Future<void> setMode(String reciterId, AudioMode mode);

  /// Emits when the reciters, or the one offered at first, changed
  Stream<void> get changes;
}
