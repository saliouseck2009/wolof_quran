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
  final bool Function(String locale) localeEnabled;
  ReminderHomeCubit(
    this.repository,
    this.rulesRepository, {
    this.localeEnabled = _allLocales,
  }) : super(ReminderHomeLoading());
  static bool _allLocales(String locale) => true;
  Future<void> load(String locale) async {
    if (!localeEnabled(locale) ||
        !(await rulesRepository.rules()).isGameEnabled('rappels')) {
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
