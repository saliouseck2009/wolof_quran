import '../../../domain/entities/quiz/quiz_content_unavailable.dart';
import '../../../domain/entities/quiz/recits_catalog.dart';
import '../../../domain/repositories/quiz/recits_repository.dart';
import '../../datasources/quiz/installed_pack_loader.dart';
import '../../datasources/quiz/quiz_content_store.dart';
import '../../models/quiz/recits_pack_model.dart';

class RecitsRepositoryImpl implements RecitsRepository {
  static const String packId = 'recits';

  final InstalledPackLoader<RecitsCatalog> _loader;

  RecitsRepositoryImpl(QuizContentStore store)
    : _loader = InstalledPackLoader(
        store,
        packId,
        (json, content) => RecitsPackModel.fromJson(
          json,
          contentVersion: content.contentVersion,
          withdrawals: content.withdrawals,
        ),
      );

  @override
  Future<RecitsCatalog> catalog() async =>
      await _loader.load() ?? (throw const QuizContentUnavailable(packId));
}
