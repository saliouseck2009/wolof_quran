import '../../entities/quiz/quiz_texts.dart';

abstract class QuizTextsRepository {
  /// The installed interface texts. Throws `QuizContentUnavailable` when
  /// the pack is not installed.
  Future<QuizTexts> texts();
}
