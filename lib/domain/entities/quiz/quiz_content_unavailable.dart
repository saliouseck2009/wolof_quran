/// The quiz content needed is not installed yet (first launch offline).
class QuizContentUnavailable implements Exception {
  final String packId;

  const QuizContentUnavailable(this.packId);

  @override
  String toString() => 'QuizContentUnavailable: pack "$packId" not installed';
}
