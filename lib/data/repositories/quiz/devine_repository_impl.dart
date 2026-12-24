import '../../../domain/entities/quiz/devine_catalog.dart';
import '../../../domain/repositories/quiz/devine_repository.dart';
import '../../datasources/quiz/installed_pack_loader.dart';
import '../../datasources/quiz/quiz_content_store.dart';
import '../../models/quiz/quiz_json.dart';

class DevineRepositoryImpl implements DevineRepository {
  DevineRepositoryImpl(QuizContentStore store, {QuizLanguageReader? language})
    : _loader = InstalledPackLoader(store, 'devine', (json, content, language) {
        final raw = json['extraits'] as List;
        return DevineCatalog(
          contentVersion: content.contentVersion,
          excerpts: [
            for (final item in raw.cast<Map<String, dynamic>>())
              DevineExcerpt(
                id: item['id'] as String,
                surah: item['sourate'] as int,
                startAyah: item['debut'] as int,
                endAyah: item['fin'] as int,
                level: item['niveau'] as String,
                note: QuizJson.field(item, 'note', language, 'devine'),
              ),
          ],
        );
      }, language: language);

  final InstalledPackLoader<DevineCatalog> _loader;

  @override
  Future<DevineCatalog> catalog() async =>
      await _loader.load() ?? (throw StateError('Devine pack unavailable'));
}
