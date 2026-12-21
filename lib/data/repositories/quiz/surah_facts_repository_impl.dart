import '../../../domain/entities/quiz/quiz_verse.dart';
import '../../../domain/entities/quiz/recits_catalog.dart';
import '../../../domain/entities/quiz/surah_facts_catalog.dart';
import '../../../domain/repositories/quiz/surah_facts_repository.dart';
import '../../datasources/quiz/installed_pack_loader.dart';
import '../../datasources/quiz/quiz_content_store.dart';

class SurahFactsRepositoryImpl implements SurahFactsRepository {
  final InstalledPackLoader<SurahFactsCatalog> _loader;

  SurahFactsRepositoryImpl(QuizContentStore store)
    : _loader = InstalledPackLoader(
        store,
        'sourates',
        (json, content) => parse(
          json,
          contentVersion: content.contentVersion,
          withdrawals: content.withdrawals,
        ),
      );

  @override
  Future<SurahFactsCatalog?> catalog() => _loader.load();

  static final _factId = RegExp(r'^(num|sens)-(\d{3})$');

  static SurahFactsCatalog parse(
    Map<String, dynamic> json, {
    required String contentVersion,
    Set<String> withdrawals = const {},
  }) {
    final names = <int, String>{};
    final meanings = <int, String>{};
    final questions = <int, Map<SurahFactKind, List<SurahQuestion>>>{};
    for (final row
        in (json['questions'] as List).cast<Map<String, dynamic>>()) {
      final match = _factId.firstMatch(row['fait_id'] as String);
      if (match == null) continue;
      final surah = int.parse(match[2]!);
      final first = row['variante'] == 1;
      final kind = match[1] == 'sens'
          ? SurahFactKind.meaning
          : first
          ? SurahFactKind.number
          : SurahFactKind.name;
      final choices = [
        for (final choice in (row['choix'] as List).cast<Map>())
          QuizChoice(
            text: choice['fr'] as String,
            correct: choice['correct'] == true,
          ),
      ];
      // The names stay known even when a question is withdrawn.
      final answer = choices.firstWhere((choice) => choice.correct).text;
      if (kind == SurahFactKind.name) names[surah] = answer;
      if (kind == SurahFactKind.meaning && first) meanings[surah] = answer;
      if (withdrawals.contains(row['id'])) continue;
      final link = row['lien'] as Map;
      final ayah = link['ayah'] as int;
      ((questions[surah] ??= {})[kind] ??= []).add(
        SurahQuestion(
          id: row['id'] as String,
          surah: surah,
          kind: kind,
          question: (row['question'] as Map)['fr'] as String,
          choices: choices,
          explanation: (row['explication'] as Map)['fr'] as String,
          link: QuizVerseRange(
            surah: link['surah'] as int,
            ayah: ayah,
            ayahEnd: link['ayah_fin'] as int? ?? ayah,
          ),
          namesSurah: first,
        ),
      );
    }
    return SurahFactsCatalog(
      contentVersion: contentVersion,
      names: names,
      meanings: meanings,
      questions: questions,
    );
  }
}
