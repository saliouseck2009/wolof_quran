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
  });

  final String contentVersion;
  final List<EpreuveReviewQuestion> questions;
  final Map<String, String> frenchVerses;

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
