import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';

import '../../../support/quiz/quiz_game_harness.dart';

void main() {
  late QuizGameHarness h;

  setUp(() async => h = await QuizGameHarness.create());
  tearDown(() => h.dispose());

  test('off: the quiz reminders are only cancelled', () async {
    final planned = await h.syncReminder();
    expect(planned, isEmpty);
    expect(h.reminders.cancels, 1);
  });

  test('on: one reminder a day for 7 days, today dropped once played', () {
    return () async {
      h.settings.value = const QuizSettings(
        reminderEnabled: true,
        reminderMoment: ReminderMoment.soir,
      );
      expect(await h.syncReminder(), hasLength(7));
      expect(h.reminders.scheduled.first.at, DateTime(2026, 12, 14, 20, 30));

      var game = await h.startDaily();
      game = (await h.answer(game, correct: false)).session;
      final planned = await h.syncReminder();

      expect(planned, hasLength(6));
      expect(planned.first.at, DateTime(2026, 12, 15, 20, 30));
      // The question missed today is due tomorrow: the revision text.
      expect(planned.first.title, '1 question à revoir');
      expect(h.reminders.scheduled, planned);
    }();
  });

  test('at the time chosen freely, whatever the moment', () async {
    h.settings.value = const QuizSettings(
      reminderEnabled: true,
      reminderMoment: ReminderMoment.midi,
      reminderMinutes: 17 * 60 + 45,
    );
    final planned = await h.syncReminder();
    expect(planned.first.at, DateTime(2026, 12, 14, 17, 45));
    expect(planned.first.title, 'Une pause de 30 secondes ?');
  });

  test('a free time borrows the words that suit it', () {
    ReminderMoment around(int hour) => ReminderMoment.around(hour * 60 + 59);
    expect([5, 7].map(around).toSet(), {ReminderMoment.fajr});
    expect([8, 12, 19].map(around).toSet(), {ReminderMoment.midi});
    expect([20, 23, 0, 3].map(around).toSet(), {ReminderMoment.soir});
  });

  test('the reminders of a day use that day’s question', () async {
    h.settings.value = const QuizSettings(reminderEnabled: true);
    final planned = await h.syncReminder();
    final tomorrow = await h.pickDaily(h.clock.today().addDays(1));
    final question = (await h.recits.catalog())
        .question(tomorrow.questionId)!
        .question;
    final body = planned.firstWhere((r) => r.at.day == 15).body;
    expect(
      body,
      question.length <= 70
          ? 'Après la prière, 30 secondes pour toi : $question'
          : 'Après la prière, 30 secondes pour toi.',
    );
  });
}
