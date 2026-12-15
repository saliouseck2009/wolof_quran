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

  /// The French text of a `{"fr": …}` object.
  static String french(Map json, String key, String where) =>
      string(map(json, key, where), 'fr', '$where.$key');
}
