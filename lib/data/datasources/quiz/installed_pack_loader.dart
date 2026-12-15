import '../../../domain/entities/quiz/installed_quiz_content.dart';
import 'quiz_content_store.dart';

/// Reads one installed pack lazily and keeps it parsed in memory until
/// another content version is installed.
class InstalledPackLoader<T> {
  final QuizContentStore _store;
  final String packId;
  final T Function(Map<String, dynamic> json, InstalledQuizContent content)
  _parse;

  String? _version;
  Future<T>? _value;

  InstalledPackLoader(this._store, this.packId, this._parse);

  /// The parsed pack of the installed version, or null when it is not
  /// installed. Throws what the parser throws on a malformed pack.
  Future<T?> load() async {
    final content = await _store.readCurrent();
    if (content == null || !content.packIds.contains(packId)) return null;
    if (_version != content.contentVersion || _value == null) {
      _version = content.contentVersion;
      _value = _store
          .readPack(content.contentVersion, packId)
          .then((json) => _parse(json, content));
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
