import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/quiz/prepare_quiz_content_usecase.dart';

/// Drives the developer page of the quiz prototype: installs the hosted
/// content, then shows what is installed.
class QuizPrototypeCubit extends Cubit<QuizPrototypeState> {
  final PrepareQuizContentUseCase _prepareContent;

  QuizPrototypeCubit(this._prepareContent)
    : super(const QuizPrototypeState.loading());

  Future<void> load() async {
    emit(const QuizPrototypeState.loading());
    final readiness = await _prepareContent();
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
