import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/reading/local_date.dart';
import '../../domain/entities/reminders/reminder_card.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../../domain/repositories/quiz/quiz_rules_repository.dart';

sealed class ReminderHomeState {}

class ReminderHomeLoading extends ReminderHomeState {}

class ReminderHomeUnavailable extends ReminderHomeState {}

class ReminderHomeLoaded extends ReminderHomeState {
  final ReminderCard card;
  ReminderHomeLoaded(this.card);
}

class ReminderHomeCubit extends Cubit<ReminderHomeState> {
  final ReminderRepository repository;
  final QuizRulesRepository rulesRepository;
  ReminderHomeCubit(this.repository, this.rulesRepository)
    : super(ReminderHomeLoading());
  Future<void> load(String locale) async {
    if (!(await rulesRepository.rules()).isGameEnabled('rappels')) {
      emit(ReminderHomeUnavailable());
      return;
    }
    final card = await repository.dailyReminder(
      localDate: LocalDate.today().toIso(),
      locale: locale,
    );
    emit(card == null ? ReminderHomeUnavailable() : ReminderHomeLoaded(card));
  }
}
