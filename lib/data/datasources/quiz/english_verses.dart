import 'package:quran/translations/en_saheeh.dart';

/// Saheeh International, already in the app: the translation of every verse
/// for the quiz in English, by `surah:ayah`. Built once, on first use.
final Map<String, String> englishVerses = {
  for (final verse in enSaheeh.cast<Map>())
    '${verse['surah_number']}:${verse['verse_number']}':
        verse['content'] as String,
};
