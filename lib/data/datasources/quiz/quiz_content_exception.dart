/// A quiz content download or installation failed.
class QuizContentException implements Exception {
  final String message;
  final Object? cause;

  const QuizContentException(this.message, [this.cause]);

  @override
  String toString() => cause == null
      ? 'QuizContentException: $message'
      : 'QuizContentException: $message ($cause)';
}

/// The hosted content needs a newer app than the installed one
/// (`app_version_min` of the manifest).
class QuizAppUpdateRequired extends QuizContentException {
  /// The version the content needs.
  final String minVersion;

  /// The version of the installed app.
  final String appVersion;

  QuizAppUpdateRequired({required this.minVersion, required this.appVersion})
    : super('Content needs app $minVersion, installed $appVersion');
}
