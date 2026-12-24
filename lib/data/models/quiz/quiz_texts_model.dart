import '../../../domain/entities/quiz/quiz_texts.dart';

/// Reads the `textes` pack: sections of string texts. Entries that are not
/// sections (such as `_info`) are ignored.
class QuizTextsModel {
  const QuizTextsModel._();

  /// The texts in [language], from `traductions.<language>`: a text that is
  /// not translated stays in French. Everything stays in French when the
  /// pack does not hold the language.
  static QuizTexts fromJson(
    Map<String, dynamic> json, {
    String language = 'fr',
  }) {
    final translations = json[_translations];
    final translated = translations is Map ? translations[language] : null;
    return QuizTexts({
      for (final section in json.entries)
        if (section.key != _translations && section.value is Map)
          section.key: {
            ..._strings(section.value),
            if (translated is Map) ..._strings(translated[section.key]),
          },
    }, language: translated is Map ? language : 'fr');
  }

  static const String _translations = 'traductions';

  static Map<String, String> _strings(Object? section) => {
    if (section is Map)
      for (final entry in section.entries)
        if (entry.value is String) '${entry.key}': entry.value as String,
  };
}
