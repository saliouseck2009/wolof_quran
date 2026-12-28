/// Whether the surahs heard from Quran Foundation may stay on the phone more
/// than a week: their terms ask that the person wants it.
abstract class KeptRecitationsRepository {
  /// Null while the person was not asked.
  bool? get keepsListened;

  Future<void> setKeepsListened(bool keeps);
}
