import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/surah_place.dart';

/// Where the reading started from the « Sourates » menu stopped: one place
/// for the whole Quran, that of the surah read last.
class SurahPlaceRepository {
  static const placeKey = 'surah_last_place';

  Future<SurahPlace?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.get(placeKey);
    return SurahPlace.tryParse(saved is String ? saved : null);
  }

  Future<void> save(SurahPlace place) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(placeKey, '$place');
  }

  /// A surah is read to its end: the menu shows the list, to choose the next
  /// one.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(placeKey);
  }
}
