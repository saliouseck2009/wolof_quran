import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/quiz/prepare_quiz_content_usecase.dart';

/// Drives the developer page of the quiz prototype: installs the hosted
/// content, then shows what is installed.
class QuizPrototypeCubit extends Cubit<QuizPrototypeState> {
  final PrepareQuizContentUseCase _prepareContent;

  QuizPrototypeCubit(this._prepareContent)
    : super(const QuizPrototypeState.loading());

  /// [force] reads the hosted manifest even if it was checked today.
  Future<void> load({bool force = false}) async {
    emit(const QuizPrototypeState.loading());
    final readiness = await _prepareContent(force: force);
    if (isClosed) return;
    emit(QuizPrototypeState.ready(readiness));
  }
}

class QuizPrototypeState extends Equatable {
  final bool isLoading;

  /// Null while loading.
  final QuizContentReadiness? readiness;

  const QuizPrototypeState.loading() : isLoading = true, readiness = null;

  const QuizPrototypeState.ready(QuizContentReadiness this.readiness)
    : isLoading = false;

  @override
  List<Object?> get props => [isLoading, readiness];
}
