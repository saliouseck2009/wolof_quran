import '../../../core/reading/local_date.dart';

/// A duel played to its end. Never the first names.
class DuelRecord {
  final String id;
  final DateTime playedAt;
  final LocalDate localDate;
  final String theme;
  final int questionCount;

  /// Player one, the owner of the phone, then player two.
  final (int, int) scores;
  final (int, int) correct;

  const DuelRecord({
    required this.id,
    required this.playedAt,
    required this.localDate,
    required this.theme,
    required this.questionCount,
    required this.scores,
    required this.correct,
  });
}

abstract class DuelRepository {
  /// Keeps the duel and counts it in its day, once per id.
  Future<void> save(DuelRecord duel);
}
