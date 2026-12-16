import '../../entities/quiz/installed_quiz_content.dart';

/// Downloads the hosted quiz packs and serves the installed version.
abstract class QuizContentRepository {
  /// Installs the latest hosted version when it differs from the installed
  /// one. Never throws: on failure the previous version stays installed and
  /// the result carries the error.
  ///
  /// Checks at most once a day once content is installed, unless [force];
  /// without installed content it always tries. [onProgress] gets the
  /// compressed bytes downloaded and the total, during an install.
  Future<QuizContentUpdate> update({
    bool force = false,
    void Function(int doneBytes, int totalBytes)? onProgress,
  });

  /// The daily [update], only for users who already have the content (it
  /// runs at app launch: people who never opened the quiz download
  /// nothing). Returns null when nothing is installed.
  Future<QuizContentUpdate?> refreshIfInstalled();

  /// The installed version, or null when nothing is installed yet.
  Future<InstalledQuizContent?> installed();

  /// Counts of the installed `recits` pack, or null when nothing is
  /// installed.
  Future<QuizContentSummary?> summary();
}
