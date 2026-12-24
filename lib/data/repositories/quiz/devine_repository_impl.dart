import '../../../domain/entities/quiz/devine_catalog.dart';
import '../../../domain/repositories/quiz/devine_repository.dart';
import '../../datasources/quiz/installed_pack_loader.dart';
import '../../datasources/quiz/quiz_content_store.dart';

class DevineRepositoryImpl implements DevineRepository {
  DevineRepositoryImpl(QuizContentStore store)
    : _loader = InstalledPackLoader(store, 'devine', (json, content, _) {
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
                note: item['note'] as String,
              ),
          ],
        );
      });

  final InstalledPackLoader<DevineCatalog> _loader;

  @override
  Future<DevineCatalog> catalog() async =>
      await _loader.load() ?? (throw StateError('Devine pack unavailable'));
}
