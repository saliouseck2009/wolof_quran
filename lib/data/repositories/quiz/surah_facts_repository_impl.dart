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
    final general = <GeneralSurahFact>[];
    for (final row
        in (json['questions'] as List).cast<Map<String, dynamic>>()) {
      final match = _factId.firstMatch(row['fait_id'] as String);
      if (match == null) {
        final fact = _general(row);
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
      final choices = _choices(row);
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
          question: (row['question'] as Map)['fr'] as String,
          choices: choices,
          explanation: (row['explication'] as Map)['fr'] as String,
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
  static GeneralSurahFact? _general(Map<String, dynamic> row) {
    final factId = row['fait_id'] as String;
    if (row['variante'] != 1 || factId.endsWith('-sens')) return null;
    return GeneralSurahFact(
      id: row['id'] as String,
      factId: factId,
      question: (row['question'] as Map)['fr'] as String,
      choices: _choices(row),
      explanation: (row['explication'] as Map)['fr'] as String,
      link: _link(row),
      level: row['niveau'] as int? ?? 1,
    );
  }

  static List<QuizChoice> _choices(Map<String, dynamic> row) => [
    for (final choice in (row['choix'] as List).cast<Map>())
      QuizChoice(
        text: choice['fr'] as String,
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
