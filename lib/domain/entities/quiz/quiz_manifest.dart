import 'package:equatable/equatable.dart';

/// The hosted list of quiz packs for one content version.
class QuizManifest extends Equatable {
  /// Manifest format the app understands.
  static const int supportedSchema = 1;

  final int schema;

  /// Version of the whole content, such as `20261215-291898ac`.
  final String contentVersion;

  final String appVersionMin;

  /// Question ids never to be offered again.
  final Set<String> withdrawals;

  final List<QuizPackInfo> packs;

  const QuizManifest({
    required this.schema,
    required this.contentVersion,
    required this.appVersionMin,
    required this.withdrawals,
    required this.packs,
  });

  QuizPackInfo? pack(String id) {
    for (final pack in packs) {
      if (pack.id == id) return pack;
    }
    return null;
  }

  @override
  List<Object?> get props => [
    schema,
    contentVersion,
    appVersionMin,
    withdrawals,
    packs,
  ];
}

/// One pack of the manifest.
class QuizPackInfo extends Equatable {
  final String id;
  final String version;

  /// Path relative to the manifest folder, such as `packs/recits-….json.gz`.
  final String file;

  /// SHA-256 of the decompressed JSON, in lowercase hex.
  final String sha256Json;

  final int gzBytes;
  final int jsonBytes;

  /// First rollout wave that needs this pack.
  final int requiredFromWave;

  const QuizPackInfo({
    required this.id,
    required this.version,
    required this.file,
    required this.sha256Json,
    required this.gzBytes,
    required this.jsonBytes,
    required this.requiredFromWave,
  });

  @override
  List<Object?> get props => [
    id,
    version,
    file,
    sha256Json,
    gzBytes,
    jsonBytes,
    requiredFromWave,
  ];
}
