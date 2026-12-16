import 'package:equatable/equatable.dart';

import '../../../core/usecases/usecase.dart';
import '../../entities/quiz/installed_quiz_content.dart';
import '../../repositories/quiz/quiz_content_repository.dart';

/// Content state after a preparation: what is installed, and why the update
/// failed when it did.
class QuizContentReadiness extends Equatable {
  /// Null when no content is installed (first launch offline).
  final QuizContentSummary? summary;

  final bool installedNewVersion;
  final String? updateError;

  const QuizContentReadiness({
    required this.summary,
    required this.installedNewVersion,
    this.updateError,
  });

  @override
  List<Object?> get props => [summary, installedNewVersion, updateError];
}

/// Updates the quiz content when possible, then describes what is
/// installed.
class PrepareQuizContentUseCase
    implements UseCase<QuizContentReadiness, NoParams> {
  final QuizContentRepository repository;

  PrepareQuizContentUseCase(this.repository);

  @override
  Future<QuizContentReadiness> call({
    NoParams params = const NoParams(),
    bool force = false,
  }) async {
    final update = await repository.update(force: force);
    return QuizContentReadiness(
      summary: await repository.summary(),
      installedNewVersion: update.installedNewVersion,
      updateError: update.error,
    );
  }
}
