import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/reciter.dart';
import '../datasources/reciter_data_source.dart';
import 'wolof_only_audio_data_source.dart';

/// Local implementation of ReciterDataSource using SharedPreferences
class ReciterLocalDataSource implements ReciterDataSource {
  static const String _selectedReciterKey = 'selected_reciter_id';

  /// The reciters heard in Wolof only.
  static const String _wolofOnlyKey = 'audio_wolof_only_reciters';

  @override
  Future<List<Reciter>> getReciters() async {
    // For now, we only support Imam Sarr
    // This can be expanded in the future to load from a remote source
    return [
      Reciter(
        id: 'imamsarr',
        name: 'Imam Sarr',
        arabicName: 'إمام سار',
        isAvailable: true,
        audioContent: ReciterAudioContent.arabicAndWolof,
        canPlayWolofOnly: WolofOnlyAudioDataSource.hasCuts('imamsarr'),
      ),
    ];
  }

  @override
  Future<Reciter?> getReciterById(String id) async {
    final reciters = await getReciters();
    try {
      return reciters.firstWhere((reciter) => reciter.id == id);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<String?> getSelectedReciterId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_selectedReciterKey);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> setSelectedReciterId(String reciterId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_selectedReciterKey, reciterId);
    } catch (_) {
      // Ignore persistence failure and keep in-memory selection flow alive.
    }
  }

  /// False when nothing was chosen: the audio is heard as it is.
  @override
  Future<bool> isWolofOnly(String reciterId) async {
    if (!WolofOnlyAudioDataSource.hasCuts(reciterId)) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_wolofOnlyKey)?.contains(reciterId) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> setWolofOnly(String reciterId, bool wolofOnly) async {
    final prefs = await SharedPreferences.getInstance();
    final reciters = {...?prefs.getStringList(_wolofOnlyKey)};
    wolofOnly ? reciters.add(reciterId) : reciters.remove(reciterId);
    await prefs.setStringList(_wolofOnlyKey, reciters.toList());
  }
}
