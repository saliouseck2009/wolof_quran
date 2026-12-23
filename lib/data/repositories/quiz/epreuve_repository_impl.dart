import '../../../domain/entities/quiz/epreuve_catalog.dart';
import '../../../domain/repositories/quiz/epreuve_repository.dart';
import '../../datasources/quiz/installed_pack_loader.dart';
import '../../datasources/quiz/quiz_content_store.dart';

class EpreuveRepositoryImpl implements EpreuveRepository {
  EpreuveRepositoryImpl(QuizContentStore store)
    : _loader = InstalledPackLoader(store, 'epreuve', (json, content) {
        final raw = json['questions'] as List;
        return EpreuveCatalog(
          contentVersion: content.contentVersion,
          questions: [
            for (final item in raw.cast<Map<String, dynamic>>())
              if (!content.withdrawals.contains(item['id']))
                EpreuveReviewQuestion(
                  id: item['id'] as String,
                  surah: item['s'] as int,
                  ayah: item['v'] as int,
                  format: item['f'] as String,
                  choices: (item['c'] as List).cast<String>(),
                  correctIndex: item['ok'] as int,
                ),
          ],
          frenchVerses: (json['textes_fr'] as Map).map(
            (key, value) => MapEntry('$key', value as String),
          ),
          isolatedLetters: {
            ...(json['lettres_isolees'] as List? ?? const []).cast<String>(),
          },
        );
      });

  final InstalledPackLoader<EpreuveCatalog> _loader;

  @override
  Future<EpreuveCatalog> catalog() async =>
      await _loader.load() ?? (throw StateError('Epreuve pack unavailable'));
}
