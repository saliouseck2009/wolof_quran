import 'dart:isolate';

import '../../../domain/entities/quiz/memorisation.dart';
import '../../../domain/repositories/quiz/memorisation_repository.dart';
import '../../datasources/quiz/installed_pack_loader.dart';
import '../../datasources/quiz/quiz_content_store.dart';

class MemorisationRepositoryImpl implements MemorisationRepository {
  final InstalledPackLoader<(String, List<MemoVerse>)> _loader;
  List<MemoVerse>? _builtFrom;
  Future<MemoCatalog>? _catalog;

  MemorisationRepositoryImpl(QuizContentStore store)
    : _loader = InstalledPackLoader(
        store,
        'memorisation',
        (json, content, _) => (
          content.contentVersion,
          [
            for (final row
                in (json['versets'] as List).cast<Map<String, dynamic>>())
              MemoVerse(
                surah: row['sourate'] as int,
                ayah: row['verset'] as int,
                juz: row['juz'] as int,
                hizb: row['hizb'] as int,
                quarter: row['rub'] as int,
                similar: (row['similaires'] as List).cast<String>().toList(),
                identicalElsewhere: row['identique_ailleurs'] == true,
                isolatedLetters: row['lettres_isolees'] == true,
              ),
          ],
        ),
      );

  @override
  Future<MemoCatalog?> catalog() async {
    final pack = await _loader.load();
    if (pack == null) return null;
    final (version, verses) = pack;
    if (!identical(_builtFrom, verses) || _catalog == null) {
      _builtFrom = verses;
      _catalog = _build(version, verses);
    }
    try {
      return await _catalog;
    } catch (_) {
      _catalog = null;
      rethrow;
    }
  }

  /// Away from the screens: it compares the text of 6 236 verses.
  static Future<MemoCatalog> _build(String version, List<MemoVerse> verses) =>
      Isolate.run(() => MemoCatalog(version, verses));
}
