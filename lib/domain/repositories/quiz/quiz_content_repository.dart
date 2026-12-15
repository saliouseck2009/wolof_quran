import '../../entities/quiz/installed_quiz_content.dart';

/// Downloads the hosted quiz packs and serves the installed version.
abstract class QuizContentRepository {
  /// Installs the latest hosted version when it differs from the installed
  /// one. Never throws: on failure the previous version stays installed and
  /// the result carries the error.
  Future<QuizContentUpdate> update();

  /// The installed version, or null when nothing is installed yet.
  Future<InstalledQuizContent?> installed();

  /// Counts of the installed `recits` pack, or null when nothing is
  /// installed.
  Future<QuizContentSummary?> summary();
}
