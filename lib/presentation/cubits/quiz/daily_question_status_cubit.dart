import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/quiz/daily_question_usecases.dart';

/// Today's question on the app home; null until its status is known.
class DailyQuestionStatusCubit extends Cubit<DailyQuestionStatus?> {
  final LoadDailyQuestionStatusUseCase _loadStatus;

  DailyQuestionStatusCubit(this._loadStatus) : super(null);

  Future<void> load() async {
    try {
      final status = await _loadStatus();
      if (!isClosed) emit(status);
    } catch (e) {
      // The home must open whatever happens to the quiz.
      log('DailyQuestionStatus: not loaded — $e');
    }
  }
}
