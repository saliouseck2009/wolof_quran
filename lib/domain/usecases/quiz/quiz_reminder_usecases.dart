import 'dart:developer';

import '../../../core/quiz/quiz_clock.dart';
import '../../../core/reading/local_date.dart';
import '../../entities/quiz/quiz_reminder_plan.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/quiz_content_repository.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/quiz_settings_repository.dart';
import '../../repositories/quiz/quiz_texts_repository.dart';
import '../../repositories/quiz/recits_repository.dart';
import 'daily_question_usecases.dart';
import 'quiz_game_usecases.dart';

/// Where the quiz reminders go: the quiz part of the app's notifications.
abstract class QuizReminderSink {
  /// Cancels the quiz reminders only.
  Future<void> cancelAll();

  Future<void> schedule(QuizReminder reminder);

  Future<bool> requestPermission();
}

/// Plans the quiz reminders of the next [daysAhead] days again. Called
/// when the quiz home opens, after the question of the day, when the
/// reminder settings change and at app launch. With the reminder off (or
/// no content yet), only cancels.
class SyncQuizReminderUseCase {
  /// iOS keeps at most 64 pending notifications for the whole app.
  static const int daysAhead = 7;

  final QuizSettingsRepository _settings;
  final QuizContentRepository _content;
  final RecitsRepository _recits;
  final QuizRulesRepository _rules;
  final QuizTextsRepository _texts;
  final QuizProgressRepository _progress;
  final QuizClock _clock;
  final QuizReminderSink _sink;
  final PickDailyQuestionUseCase _pick;

  SyncQuizReminderUseCase({
    required QuizSettingsRepository settings,
    required QuizContentRepository content,
    required RecitsRepository recits,
    required QuizRulesRepository rules,
    required QuizTextsRepository texts,
    required QuizProgressRepository progress,
    required QuizClock clock,
    required QuizReminderSink sink,
  }) : _settings = settings,
       _content = content,
       _recits = recits,
       _rules = rules,
       _texts = texts,
       _progress = progress,
       _clock = clock,
       _sink = sink,
       _pick = PickDailyQuestionUseCase(recits, progress);

  Future<List<QuizReminder>> call() async {
    try {
      await _sink.cancelAll();
      final settings = await _settings.settings();
      if (!settings.reminderEnabled) return const [];
      if (await _content.installed() == null) return const [];
      final reminders = await plan();
      for (final reminder in reminders) {
        await _sink.schedule(reminder);
      }
      return reminders;
    } catch (e) {
      log('SyncQuizReminder: not planned — $e');
      return const [];
    }
  }

  /// Asks for the notification permission (Android 13+, iOS).
  Future<bool> requestPermission() => _sink.requestPermission();

  /// The reminders [call] schedules, for the preview and tests.
  Future<List<QuizReminder>> plan() async {
    final settings = await _settings.settings();
    final rules = await _rules.rules();
    final catalog = await _recits.catalog();
    final today = _clock.today();
    final days = [
      for (var i = 0; i < daysAhead; i++)
        await day(today.addDays(i), catalog: catalog),
    ];
    final played =
        (await _progress.latestSession(
          QuizSessionKind.dailyQuestion,
          today.toIso(),
        ))?.answers.isNotEmpty ??
        false;
    return QuizReminderPlan.plan(
      now: _clock.now(),
      minutesOfDay: rules.reminderMinutesOf(settings.reminderMoment.id),
      moment: settings.reminderMoment,
      days: days,
      todayPlayed: played,
      texts: await _texts.texts(),
    );
  }

  /// What the reminder of [date] needs: its due cards and question.
  Future<QuizReminderDay> day(LocalDate date, {RecitsCatalog? catalog}) async {
    final recits = catalog ?? await _recits.catalog();
    final pick = await _pick(date);
    final due = await playableDueCards(
      _progress,
      recits,
      date,
      limit: StartRevisionUseCase.maxCards,
    );
    return QuizReminderDay(
      date: date,
      dueReviews: due.length,
      question: recits.question(pick.questionId)?.question ?? '',
    );
  }
}
