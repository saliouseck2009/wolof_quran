import '../../../domain/entities/quiz/installed_quiz_content.dart';
import 'quiz_content_store.dart';

/// The language to read a pack in; see `QuizLanguageUseCase`.
typedef QuizLanguageReader = Future<String> Function();

/// Reads one installed pack lazily and keeps it parsed in memory until
/// another content version is installed, or another language is chosen.
class InstalledPackLoader<T> {
  final QuizContentStore _store;
  final String packId;

  /// Runs in an isolate, see [QuizContentStore.parsePack].
  final T Function(
    Map<String, dynamic> json,
    InstalledQuizContent content,
    String language,
  )
  _parse;

  /// Null for a pack without texts, or in French only.
  final QuizLanguageReader? _language;

  (String, String)? _key;
  Future<T>? _value;

  InstalledPackLoader(
    this._store,
    this.packId,
    this._parse, {
    QuizLanguageReader? language,
  }) : _language = language;

  // Static: the closure sent to the isolate must not hold this loader.
  static T Function(Map<String, dynamic>) _parser<T>(
    T Function(Map<String, dynamic>, InstalledQuizContent, String) parse,
    InstalledQuizContent content,
    String language,
  ) =>
      (json) => parse(json, content, language);

  /// The parsed pack of the installed version, or null when it is not
  /// installed. Throws what the parser throws on a malformed pack.
  Future<T?> load() async {
    final content = await _store.readCurrent();
    if (content == null || !content.packIds.contains(packId)) return null;
    final language = await _language?.call() ?? 'fr';
    final key = (content.contentVersion, language);
    if (_key != key || _value == null) {
      _key = key;
      _value = _store.parsePack(
        content.contentVersion,
        packId,
        _parser(_parse, content, language),
      );
    }
    try {
      return await _value;
    } catch (_) {
      // Do not keep a failure: the next call reads the file again.
      _value = null;
      rethrow;
    }
  }
}
