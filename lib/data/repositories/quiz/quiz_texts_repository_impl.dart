import '../../../domain/entities/quiz/quiz_content_unavailable.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/repositories/quiz/quiz_texts_repository.dart';
import '../../datasources/quiz/installed_pack_loader.dart';
import '../../datasources/quiz/quiz_content_store.dart';
import '../../models/quiz/quiz_texts_model.dart';

class QuizTextsRepositoryImpl implements QuizTextsRepository {
  static const String packId = 'textes';

  final InstalledPackLoader<QuizTexts> _loader;

  QuizTextsRepositoryImpl(
    QuizContentStore store, {
    QuizLanguageReader? language,
  }) : _loader = InstalledPackLoader(
         store,
         packId,
         (json, _, language) =>
             QuizTextsModel.fromJson(json, language: language),
         language: language,
       );

  @override
  Future<QuizTexts> texts() async =>
      await _loader.load() ?? (throw const QuizContentUnavailable(packId));
}
