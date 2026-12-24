import '../../repositories/quiz/quiz_rules_repository.dart';

/// The language the whole quiz is shown in: the language of the app once
/// the content opens it (`langues` of the rules), French until then. One
/// answer for every game, since they share the same texts.
class QuizLanguageUseCase {
  /// The language the content is written in.
  static const String source = 'fr';

  final Future<String> Function() _appLanguage;
  final QuizRulesRepository _rules;

  const QuizLanguageUseCase(this._appLanguage, this._rules);

  Future<String> call() async {
    final app = await _appLanguage();
    if (app == source) return source;
    return (await _rules.rules()).languages.contains(app) ? app : source;
  }
}
