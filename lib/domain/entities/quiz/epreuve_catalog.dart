class EpreuveReviewQuestion {
  const EpreuveReviewQuestion({
    required this.id,
    required this.surah,
    required this.ayah,
    required this.format,
    required this.choices,
    required this.correctIndex,
  });

  final String id;
  final int surah;
  final int ayah;
  final String format;
  final List<String> choices;
  final int correctIndex;
}

class EpreuveCatalog {
  const EpreuveCatalog({
    required this.contentVersion,
    required this.questions,
    required this.frenchVerses,
    this.isolatedLetters = const {},
  });

  final String contentVersion;
  final List<EpreuveReviewQuestion> questions;

  /// The translation of every verse of the Quran.
  final Map<String, String> frenchVerses;

  /// Verses made of letters only (`2:1`).
  final Set<String> isolatedLetters;

  static final _bySurah = Expando<Map<int, List<EpreuveReviewQuestion>>>();
  static final _byId = Expando<Map<String, EpreuveReviewQuestion>>();

  /// The questions of [surah], indexed once per catalog.
  List<EpreuveReviewQuestion> ofSurah(int surah) {
    final index = _bySurah[this] ??= () {
      final map = <int, List<EpreuveReviewQuestion>>{};
      for (final question in questions) {
        (map[question.surah] ??= []).add(question);
      }
      return map;
    }();
    return index[surah] ?? const [];
  }

  EpreuveReviewQuestion? byId(String id) => (_byId[this] ??= {
    for (final question in questions) question.id: question,
  })[id];

  EpreuveReviewQuestion? byKey(int surah, int ayah, String format) {
    for (final question in questions) {
      if (question.surah == surah &&
          question.ayah == ayah &&
          question.format == format) {
        return question;
      }
    }
    return null;
  }
}
