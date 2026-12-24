import '../../../domain/entities/quiz/quiz_verse.dart';
import '../../../domain/entities/quiz/recits_catalog.dart';
import 'quiz_json.dart';

typedef _Name = String Function(Map json, String where);

/// Reads the `recits` pack (French keys, see `docs/quiz/README.md`).
class RecitsPackModel {
  const RecitsPackModel._();

  /// Throws [FormatException] on a malformed pack. Questions whose id is
  /// in [withdrawals] are left out. The texts are in [language], in French
  /// where they are not translated; [verses] replaces the translation of the
  /// verses that the pack holds in French.
  static RecitsCatalog fromJson(
    Map<String, dynamic> json, {
    required String contentVersion,
    required Set<String> withdrawals,
    String language = 'fr',
    Map<String, String>? verses,
  }) {
    final questions = QuizJson.list(json, 'questions', 'recits');
    final translations = json['textes_fr'];
    // The name of a story links its rounds and questions: the same everywhere.
    final names = {
      for (final recit in QuizJson.list(json, 'recits', 'recits').cast<Map>())
        '${recit['personnage']}': QuizJson.field(
          recit,
          'personnage',
          language,
          'recit ${recit['id']}',
        ),
    };
    String name(Map json, String where) {
      final french = QuizJson.string(json, 'personnage', where);
      return names[french] ?? french;
    }

    return RecitsCatalog(
      contentVersion: contentVersion,
      recits: [
        for (final recit in QuizJson.list(json, 'recits', 'recits'))
          _recit(recit as Map, name),
      ],
      manches: [
        for (final manche in QuizJson.list(json, 'manches', 'recits'))
          _manche(manche as Map, name, language),
      ],
      questions: [
        for (final question in questions)
          if (!withdrawals.contains((question as Map)['id']))
            _question(question, name, language),
      ],
      packQuestionCount: questions.length,
      translations:
          verses ??
          (translations is Map
              ? {
                  for (final entry in translations.entries)
                    if (entry.value is String)
                      '${entry.key}': entry.value as String,
                }
              : const {}),
    );
  }

  static Recit _recit(Map json, _Name name) {
    final where = 'recit ${json['id']}';
    return Recit(
      id: QuizJson.string(json, 'id', where),
      order: QuizJson.integer(json, 'ordre', where),
      character: name(json, where),
      nameAr: QuizJson.string(json, 'nom_ar', where),
      mancheIds: QuizJson.list(json, 'manches', where).cast<String>(),
      questionCount: QuizJson.integer(json, 'nb_questions', where),
      maxStars: QuizJson.integer(json, 'etoiles_max', where),
      surahs: QuizJson.list(json, 'sourates', where).cast<int>(),
    );
  }

  static Manche _manche(Map json, _Name name, String language) {
    final where = 'manche ${json['id']}';
    return Manche(
      id: QuizJson.string(json, 'id', where),
      character: name(json, where),
      number: QuizJson.integer(json, 'manche', where),
      title: QuizJson.field(json, 'titre', language, where),
      hook: QuizJson.field(json, 'accroche', language, where),
      questionCount: QuizJson.integer(json, 'nb_questions', where),
      verses: QuizJson.string(json, 'versets', where),
    );
  }

  static RecitQuestion _question(Map json, _Name name, String language) {
    final where = 'question ${json['id']}';
    final link = QuizJson.map(json, 'lien', where);
    final hint = json['verset_indice'];
    final choices = [
      for (final choice in QuizJson.list(json, 'choix', where))
        QuizChoice(
          text: QuizJson.ofLanguage(choice as Map, language, '$where choix'),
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
      character: name(json, where),
      manche: QuizJson.integer(json, 'manche', where),
      mancheTitle: QuizJson.field(json, 'manche_titre', language, where),
      level: json['niveau'] as int? ?? 1,
      theme: json['theme'] as String? ?? '',
      question: QuizJson.text(json, 'question', language, where),
      choices: choices,
      explanation: QuizJson.text(json, 'explication', language, where),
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
