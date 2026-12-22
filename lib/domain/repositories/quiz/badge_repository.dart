import '../../entities/quiz/quiz_badge.dart';

/// The badges earned (`quiz_badges`).
abstract class BadgeRepository {
  /// Earned badges, whether already announced.
  Future<Map<QuizBadge, ({DateTime earnedAt, bool announced})>> earned();

  /// Keeps [badges] as earned; those already earned keep their date.
  Future<void> earn(Iterable<QuizBadge> badges, DateTime at);

  Future<void> markAnnounced(Iterable<QuizBadge> badges, DateTime at);
}
