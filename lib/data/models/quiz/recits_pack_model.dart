import '../../../domain/entities/quiz/quiz_verse.dart';
import '../../../domain/entities/quiz/recits_catalog.dart';
import 'quiz_json.dart';

/// Reads the `recits` pack (French keys, see `docs/quiz/README.md`).
class RecitsPackModel {
  const RecitsPackModel._();

  /// Throws [FormatException] on a malformed pack. Questions whose id is
  /// in [withdrawals] are left out.
  static RecitsCatalog fromJson(
    Map<String, dynamic> json, {
    required String contentVersion,
    required Set<String> withdrawals,
  }) {
    final questions = QuizJson.list(json, 'questions', 'recits');
    final frenchVerses = json['textes_fr'];
    return RecitsCatalog(
      contentVersion: contentVersion,
      recits: [
        for (final recit in QuizJson.list(json, 'recits', 'recits'))
          _recit(recit as Map),
      ],
      manches: [
        for (final manche in QuizJson.list(json, 'manches', 'recits'))
          _manche(manche as Map),
      ],
      questions: [
        for (final question in questions)
          if (!withdrawals.contains((question as Map)['id']))
            _question(question),
      ],
      packQuestionCount: questions.length,
      frenchVerses: frenchVerses is Map
          ? {
              for (final entry in frenchVerses.entries)
                if (entry.value is String)
                  '${entry.key}': entry.value as String,
            }
          : const {},
    );
  }

  static Recit _recit(Map json) {
    final where = 'recit ${json['id']}';
    return Recit(
      id: QuizJson.string(json, 'id', where),
      order: QuizJson.integer(json, 'ordre', where),
      character: QuizJson.string(json, 'personnage', where),
      nameAr: QuizJson.string(json, 'nom_ar', where),
      mancheIds: QuizJson.list(json, 'manches', where).cast<String>(),
      questionCount: QuizJson.integer(json, 'nb_questions', where),
      maxStars: QuizJson.integer(json, 'etoiles_max', where),
      surahs: QuizJson.list(json, 'sourates', where).cast<int>(),
    );
  }

  static Manche _manche(Map json) {
    final where = 'manche ${json['id']}';
    return Manche(
      id: QuizJson.string(json, 'id', where),
      character: QuizJson.string(json, 'personnage', where),
      number: QuizJson.integer(json, 'manche', where),
      title: QuizJson.string(json, 'titre', where),
      hook: QuizJson.string(json, 'accroche', where),
      questionCount: QuizJson.integer(json, 'nb_questions', where),
      verses: QuizJson.string(json, 'versets', where),
    );
  }

  static RecitQuestion _question(Map json) {
    final where = 'question ${json['id']}';
    final link = QuizJson.map(json, 'lien', where);
    final hint = json['verset_indice'];
    final choices = [
      for (final choice in QuizJson.list(json, 'choix', where))
        QuizChoice(
          text: QuizJson.string(choice as Map, 'fr', '$where choix'),
          correct: QuizJson.boolean(choice, 'correct', '$where choix'),
        ),
    ];
    if (choices.where((choice) => choice.correct).length != 1) {
      throw FormatException('$where: exactly one right choice expected');
    }
    final ayah = QuizJson.integer(link, 'ayah', '$where.lien');
    return RecitQuestion(
      id: QuizJson.string(json, 'id', where),
      factId: QuizJson.string(json, 'fait_id', where),
      variant: QuizJson.integer(json, 'variante', where),
      character: QuizJson.string(json, 'personnage', where),
      manche: QuizJson.integer(json, 'manche', where),
      mancheTitle: QuizJson.string(json, 'manche_titre', where),
      level: json['niveau'] as int? ?? 1,
      theme: json['theme'] as String? ?? '',
      question: QuizJson.french(json, 'question', where),
      choices: choices,
      explanation: QuizJson.french(json, 'explication', where),
      link: QuizVerseRange(
        surah: QuizJson.integer(link, 'surah', '$where.lien'),
        ayah: ayah,
        ayahEnd: link['ayah_fin'] as int? ?? ayah,
      ),
      hint: hint is Map
          ? QuizVerseHint(
              surah: QuizJson.integer(hint, 'surah', '$where.verset_indice'),
              ayah: QuizJson.integer(hint, 'ayah', '$where.verset_indice'),
              reason: hint['raison'] as String? ?? '',
            )
          : null,
    );
  }
}
