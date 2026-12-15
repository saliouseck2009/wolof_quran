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
