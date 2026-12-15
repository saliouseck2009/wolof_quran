import '../../../domain/entities/quiz/quiz_texts.dart';

/// Reads the `textes` pack: sections of string texts. Entries that are not
/// sections (such as `_info`) are ignored.
class QuizTextsModel {
  const QuizTextsModel._();

  static QuizTexts fromJson(Map<String, dynamic> json) => QuizTexts({
    for (final section in json.entries)
      if (section.value is Map)
        section.key: {
          for (final entry in (section.value as Map).entries)
            if (entry.value is String) '${entry.key}': entry.value as String,
        },
  });
}
