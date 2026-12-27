import '../../domain/entities/audio_mode.dart';
import '../../domain/entities/reciter.dart';

/// Data source for managing reciter data
abstract class ReciterDataSource {
  Future<List<Reciter>> getReciters();
  Future<Reciter?> getReciterById(String id);

  /// The reciter to hear. Reading it never writes it.
  Future<String> getSelectedReciterId();
  Future<void> setSelectedReciterId(String reciterId);

  /// Writes down the reciter and the mode of now, if nothing was chosen yet.
  Future<void> keepSelection();

  /// The name of the selected reciter if the catalogue no longer has him.
  /// From then on, Imam Sarr is selected.
  Future<String?> takeWithdrawnSelection();

  /// The recordings of Imam Sarr that explain a verse to this person: with
  /// the Arabic, or his Wolof alone.
  Future<String> imamId();

  Future<AudioMode> modeOf(String reciterId);
  Future<void> setMode(String reciterId, AudioMode mode);

  /// Emits when the reciters, or the one offered at first, changed.
  Stream<void> get changes;
}
