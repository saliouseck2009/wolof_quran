import '../../../domain/entities/quiz/quiz_manifest.dart';

/// Reads the hosted `manifest.json` (French keys, as built by
/// `docs/quiz/tools/build_content.py`).
class QuizManifestModel {
  const QuizManifestModel._();

  /// Throws [FormatException] when a required field is missing or has the
  /// wrong type.
  static QuizManifest fromJson(Map<String, dynamic> json) {
    final packs = json['packs'];
    if (packs is! List) {
      throw const FormatException('Quiz manifest: "packs" must be a list');
    }
    final withdrawals = json['retraits'];
    return QuizManifest(
      schema: _int(json, 'schema'),
      contentVersion: _string(json, 'version_contenu'),
      appVersionMin: json['app_version_min'] as String? ?? '0.0.0',
      withdrawals: withdrawals is List
          ? withdrawals.whereType<String>().toSet()
          : const {},
      packs: [
        for (final pack in packs)
          if (pack is Map) _pack(Map<String, dynamic>.from(pack)),
      ],
    );
  }

  static QuizPackInfo _pack(Map<String, dynamic> json) => QuizPackInfo(
    id: _string(json, 'id'),
    version: _string(json, 'version'),
    file: _string(json, 'fichier'),
    sha256Json: _string(json, 'sha256_json').toLowerCase(),
    gzBytes: json['octets_gz'] as int? ?? 0,
    jsonBytes: json['octets_json'] as int? ?? 0,
    requiredFromWave: json['requis_des_vague'] as int? ?? 0,
  );

  static String _string(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('Quiz manifest: "$key" must be a non-empty string');
  }

  static int _int(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    throw FormatException('Quiz manifest: "$key" must be an integer');
  }
}
