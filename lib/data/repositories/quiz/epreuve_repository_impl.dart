import '../../../domain/entities/quiz/epreuve_catalog.dart';
import '../../../domain/repositories/quiz/epreuve_repository.dart';
import '../../datasources/quiz/english_verses.dart';
import '../../datasources/quiz/installed_pack_loader.dart';
import '../../datasources/quiz/quiz_content_store.dart';

class EpreuveRepositoryImpl implements EpreuveRepository {
  EpreuveRepositoryImpl(QuizContentStore store, {QuizLanguageReader? language})
    : _loader = InstalledPackLoader(store, 'epreuve', (
        json,
        content,
        language,
      ) {
        final raw = json['questions'] as List;
        final translations = language == 'en'
            ? englishVerses
            : {
                for (final verse in (json['textes_fr'] as Map).entries)
                  '${verse.key}': verse.value as String,
              };
        // The same verse is a choice of many questions.
        final plain = <String, String>{};
        // Two verses may read the same in one language only: the question
        // would then show two right answers.
        bool distinct(List<String> choices) =>
            {
              for (final ref in choices)
                plain[ref] ??= _plain(translations[ref] ?? ref),
            }.length ==
            choices.length;
        return EpreuveCatalog(
          contentVersion: content.contentVersion,
          questions: [
            for (final item in raw.cast<Map<String, dynamic>>())
              if (!content.withdrawals.contains(item['id']) &&
                  distinct((item['c'] as List).cast<String>()))
                EpreuveReviewQuestion(
                  id: item['id'] as String,
                  surah: item['s'] as int,
                  ayah: item['v'] as int,
                  format: item['f'] as String,
                  choices: (item['c'] as List).cast<String>(),
                  correctIndex: item['ok'] as int,
                ),
          ],
          translations: translations,
          isolatedLetters: {
            ...(json['lettres_isolees'] as List? ?? const []).cast<String>(),
          },
        );
      }, language: language);

  /// Letters and digits only, for comparing two translations.
  static String _plain(String text) {
    final plain = StringBuffer();
    var gap = false;
    for (final rune in text.toLowerCase().runes) {
      if (_kept[rune] ??= _letter.hasMatch(String.fromCharCode(rune))) {
        if (gap && plain.isNotEmpty) plain.write(' ');
        gap = false;
        plain.writeCharCode(rune);
      } else {
        gap = true;
      }
    }
    return plain.toString();
  }

  /// Slow on a whole text: asked once for each character of the alphabet.
  static final _letter = RegExp(r'[\p{L}\p{N}]', unicode: true);
  static final _kept = <int, bool>{};

  final InstalledPackLoader<EpreuveCatalog> _loader;

  @override
  Future<EpreuveCatalog> catalog() async =>
      await _loader.load() ?? (throw StateError('Epreuve pack unavailable'));
}
