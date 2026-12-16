import '../../../core/reading/local_date.dart';
import 'quiz_settings.dart';
import 'quiz_texts.dart';

/// A quiz notification to schedule (id in the quiz range of the app's
/// notifications).
class QuizReminder {
  final int id;
  final DateTime at;
  final String title;
  final String body;
  final String payload;

  const QuizReminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.payload,
  });

  @override
  String toString() => 'QuizReminder($id, $at, $title)';
}

/// What a day's reminder needs to know.
class QuizReminderDay {
  final LocalDate date;

  /// Review cards due that day (known in advance: due dates are stored).
  final int dueReviews;

  /// The question of that day, to give a taste of it.
  final String question;

  const QuizReminderDay({
    required this.date,
    required this.dueReviews,
    required this.question,
  });
}

/// The daily reminders of the next days: at most one a day, at the chosen
/// moment, none today when the question of the day is already played or
/// the time is past. The text depends on the day: cards due → the revision
/// text; else the question of the day with a taste of it.
class QuizReminderPlan {
  /// First notification id of the quiz (`NotificationFeature.quiz`).
  static const int firstId = 20000;

  /// The longest question used as a taste (decision Q8): longer ones get
  /// the text without taste.
  static const int maxTeaserLength = 70;

  static const String payload = 'quiz:qdj';

  const QuizReminderPlan._();

  static List<QuizReminder> plan({
    required DateTime now,
    required int minutesOfDay,
    required ReminderMoment moment,
    required List<QuizReminderDay> days,
    required bool todayPlayed,
    required QuizTexts texts,
  }) {
    final today = LocalDate.fromDateTime(now);
    final reminders = <QuizReminder>[];
    for (final day in days) {
      final offset = today.daysUntil(day.date);
      if (offset < 0) continue;
      if (offset == 0 && todayPlayed) continue;
      final at = DateTime(
        day.date.year,
        day.date.month,
        day.date.day,
        minutesOfDay ~/ 60,
        minutesOfDay % 60,
      );
      if (!at.isAfter(now)) continue;
      final (title, body) = textsFor(day, moment, texts);
      reminders.add(
        QuizReminder(
          id: firstId + offset,
          at: at,
          title: title,
          body: body,
          payload: payload,
        ),
      );
    }
    return reminders;
  }

  /// Title and body of the reminder of [day] (also shown as the preview
  /// of FunRappel).
  static (String, String) textsFor(
    QuizReminderDay day,
    ReminderMoment moment,
    QuizTexts texts,
  ) {
    if (day.dueReviews > 0) {
      return (
        day.dueReviews == 1
            ? texts.of(QuizTextKeys.notificationsRevisionTitreUne)
            : texts.of(QuizTextKeys.notificationsRevisionTitre, {
                'n': day.dueReviews,
              }),
        texts.of(QuizTextKeys.notificationsRevisionTexte),
      );
    }
    final teaser = day.question.length <= maxTeaserLength ? day.question : null;
    final (titleKey, bodyKey, plainKey) = switch (moment) {
      ReminderMoment.fajr => (
        QuizTextKeys.notificationsQdjFajrTitre,
        QuizTextKeys.notificationsQdjFajrTexte,
        QuizTextKeys.notificationsQdjFajrTexteSans,
      ),
      ReminderMoment.midi => (
        QuizTextKeys.notificationsQdjMidiTitre,
        QuizTextKeys.notificationsQdjMidiTexte,
        QuizTextKeys.notificationsQdjMidiTexteSans,
      ),
      ReminderMoment.soir => (
        QuizTextKeys.notificationsQdjSoirTitre,
        QuizTextKeys.notificationsQdjSoirTexte,
        QuizTextKeys.notificationsQdjSoirTexteSans,
      ),
    };
    return (
      texts.of(titleKey),
      teaser == null
          ? texts.of(plainKey)
          : texts.of(bodyKey, {'teaser': teaser}),
    );
  }
}
