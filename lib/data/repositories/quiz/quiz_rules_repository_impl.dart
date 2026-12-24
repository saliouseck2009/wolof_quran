import 'dart:developer';

import '../../../domain/entities/quiz/quiz_rules.dart';
import '../../../domain/repositories/quiz/quiz_rules_repository.dart';
import '../../datasources/quiz/installed_pack_loader.dart';
import '../../datasources/quiz/quiz_content_store.dart';
import '../../models/quiz/quiz_rules_model.dart';

class QuizRulesRepositoryImpl implements QuizRulesRepository {
  final InstalledPackLoader<QuizRules> _loader;

  QuizRulesRepositoryImpl(QuizContentStore store)
    : _loader = InstalledPackLoader(
        store,
        'regles',
        (json, _, _) => QuizRulesModel.fromJson(json),
      );

  @override
  Future<QuizRules> rules() async {
    try {
      return await _loader.load() ?? QuizRules.defaults;
    } catch (e) {
      log('QuizRulesRepository: unreadable rules, defaults used — $e');
      return QuizRules.defaults;
    }
  }
}
