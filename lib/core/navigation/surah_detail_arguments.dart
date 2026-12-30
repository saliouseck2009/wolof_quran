class SurahDetailArguments {
  final int surahNumber;
  final int? initialAyahNumber;

  /// Opened from the list of surahs, which is the page under it: the place
  /// where the reading stops is kept for the next time.
  final bool fromSurahList;

  /// Opened where the reading had stopped, without going through the list.
  final bool resumed;

  const SurahDetailArguments({
    required this.surahNumber,
    this.initialAyahNumber,
    this.fromSurahList = false,
    this.resumed = false,
  });
}
