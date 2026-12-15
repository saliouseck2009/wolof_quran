import '../../entities/quiz/quiz_rules.dart';

abstract class QuizRulesRepository {
  /// The installed rules, or [QuizRules.defaults] when the pack is missing
  /// or unreadable.
  Future<QuizRules> rules();
}
