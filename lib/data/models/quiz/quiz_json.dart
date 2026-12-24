/// Strict readers for pack JSON: a missing or mistyped field throws
/// [FormatException] naming it.
class QuizJson {
  const QuizJson._();

  static String string(Map json, String key, String where) {
    final value = json[key];
    if (value is String) return value;
    throw FormatException('$where: "$key" must be a string');
  }

  static int integer(Map json, String key, String where) {
    final value = json[key];
    if (value is int) return value;
    throw FormatException('$where: "$key" must be an integer');
  }

  static bool boolean(Map json, String key, String where) {
    final value = json[key];
    if (value is bool) return value;
    throw FormatException('$where: "$key" must be a boolean');
  }

  static Map map(Map json, String key, String where) {
    final value = json[key];
    if (value is Map) return value;
    throw FormatException('$where: "$key" must be an object');
  }

  static List list(Map json, String key, String where) {
    final value = json[key];
    if (value is List) return value;
    throw FormatException('$where: "$key" must be a list');
  }

  /// The text of a `{"fr": …, "en": …}` object in [language], in French
  /// when it is not translated.
  static String text(Map json, String key, String language, String where) =>
      ofLanguage(map(json, key, where), language, '$where.$key');

  static String ofLanguage(Map texts, String language, String where) {
    final translated = texts[language];
    return translated is String ? translated : string(texts, 'fr', where);
  }

  /// A field whose translation stands next to it: `titre`, `titre_en`.
  static String field(Map json, String key, String language, String where) {
    final translated = json['${key}_$language'];
    return translated is String ? translated : string(json, key, where);
  }
}
