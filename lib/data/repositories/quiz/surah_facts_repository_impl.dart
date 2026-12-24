import '../../../domain/entities/quiz/quiz_verse.dart';
import '../../../domain/entities/quiz/recits_catalog.dart';
import '../../../domain/entities/quiz/surah_facts_catalog.dart';
import '../../../domain/repositories/quiz/surah_facts_repository.dart';
import '../../datasources/quiz/installed_pack_loader.dart';
import '../../datasources/quiz/quiz_content_store.dart';
import '../../models/quiz/quiz_json.dart';

class SurahFactsRepositoryImpl implements SurahFactsRepository {
  final InstalledPackLoader<SurahFactsCatalog> _loader;

  SurahFactsRepositoryImpl(
    QuizContentStore store, {
    QuizLanguageReader? language,
  }) : _loader = InstalledPackLoader(
         store,
         'sourates',
         (json, content, language) => parse(
           json,
           contentVersion: content.contentVersion,
           withdrawals: content.withdrawals,
           language: language,
         ),
         language: language,
       );

  @override
  Future<SurahFactsCatalog?> catalog() => _loader.load();

  static final _factId = RegExp(r'^(num|sens)-(\d{3})$');

  static SurahFactsCatalog parse(
    Map<String, dynamic> json, {
    required String contentVersion,
    Set<String> withdrawals = const {},
    String language = 'fr',
  }) {
    final names = <int, String>{};
    final meanings = <int, String>{};
    final questions = <int, Map<SurahFactKind, List<SurahQuestion>>>{};
    final general = <GeneralSurahFact>[];
    for (final row
        in (json['questions'] as List).cast<Map<String, dynamic>>()) {
      final match = _factId.firstMatch(row['fait_id'] as String);
      if (match == null) {
        final fact = _general(row, language);
        if (fact != null && !withdrawals.contains(fact.id)) general.add(fact);
        continue;
      }
      final surah = int.parse(match[2]!);
      final first = row['variante'] == 1;
      final kind = match[1] == 'sens'
          ? SurahFactKind.meaning
          : first
          ? SurahFactKind.number
          : SurahFactKind.name;
      final choices = _choices(row, language);
      // The names stay known even when a question is withdrawn.
      final answer = choices.firstWhere((choice) => choice.correct).text;
      if (kind == SurahFactKind.name) names[surah] = answer;
      if (kind == SurahFactKind.meaning && first) meanings[surah] = answer;
      if (withdrawals.contains(row['id'])) continue;
      ((questions[surah] ??= {})[kind] ??= []).add(
        SurahQuestion(
          id: row['id'] as String,
          surah: surah,
          kind: kind,
          question: QuizJson.text(row, 'question', language, '${row['id']}'),
          choices: choices,
          explanation: QuizJson.text(
            row,
            'explication',
            language,
            '${row['id']}',
          ),
          link: _link(row),
          namesSurah: first,
          level: row['niveau'] as int? ?? 1,
        ),
      );
    }
    // « Quel est le numéro de la sourate Maryam ? » is there twice.
    final asked = {
      for (final kinds in questions.values)
        for (final list in kinds.values)
          for (final question in list) question.question.trim().toLowerCase(),
    };
    general.removeWhere(
      (fact) => asked.contains(fact.question.trim().toLowerCase()),
    );
    return SurahFactsCatalog(
      contentVersion: contentVersion,
      names: names,
      meanings: meanings,
      questions: questions,
      general: general,
    );
  }

  /// A question about the whole Quran, in its first wording; null for the
  /// meanings, already asked by `sens-NNN`.
  static GeneralSurahFact? _general(Map<String, dynamic> row, String language) {
    final factId = row['fait_id'] as String;
    if (row['variante'] != 1 || factId.endsWith('-sens')) return null;
    return GeneralSurahFact(
      id: row['id'] as String,
      factId: factId,
      question: QuizJson.text(row, 'question', language, '${row['id']}'),
      choices: _choices(row, language),
      explanation: QuizJson.text(row, 'explication', language, '${row['id']}'),
      link: _link(row),
      level: row['niveau'] as int? ?? 1,
    );
  }

  static List<QuizChoice> _choices(Map<String, dynamic> row, String language) =>
      [
        for (final choice in (row['choix'] as List).cast<Map>())
          QuizChoice(
            text: QuizJson.ofLanguage(choice, language, '${row['id']}'),
            correct: choice['correct'] == true,
          ),
      ];

  static QuizVerseRange _link(Map<String, dynamic> row) {
    final link = row['lien'] as Map;
    final ayah = link['ayah'] as int;
    return QuizVerseRange(
      surah: link['surah'] as int,
      ayah: ayah,
      ayahEnd: link['ayah_fin'] as int? ?? ayah,
    );
  }
}
