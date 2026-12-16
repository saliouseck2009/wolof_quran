import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_reminder_plan.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';

QuizTexts _texts() {
  final json =
      jsonDecode(File('docs/quiz/textes/textes-quiz.json').readAsStringSync())
          as Map<String, dynamic>;
  return QuizTexts({
    for (final entry in json.entries)
      if (entry.value is Map)
        entry.key: {
          for (final text in (entry.value as Map).entries)
            '${text.key}': '${text.value}',
        },
  });
}

void main() {
  final texts = _texts();
  final monday = DateTime(2026, 12, 14, 10);
  const short = 'Quel oiseau apporte des nouvelles à Sulayman ?';
  final long = 'x' * 71;

  List<QuizReminderDay> week({Map<int, int> due = const {}}) => [
    for (var i = 0; i < 7; i++)
      QuizReminderDay(
        date: const LocalDate(2026, 12, 14).addDays(i),
        dueReviews: due[i] ?? 0,
        question: i == 2 ? long : short,
      ),
  ];

  test('one a day at the chosen time; today skipped once the time passed', () {
    final plan = QuizReminderPlan.plan(
      now: monday,
      minutesOfDay: 6 * 60 + 30,
      moment: ReminderMoment.fajr,
      days: week(),
      todayPlayed: false,
      texts: texts,
    );

    expect(plan, hasLength(6));
    expect(plan.first.at, DateTime(2026, 12, 15, 6, 30));
    expect(plan.first.id, 20001);
    expect(plan.map((r) => r.payload).toSet(), {'quiz:qdj'});
    expect(plan.first.title, 'Ta question du jour est prête');
    expect(plan.first.body, 'Après la prière, 30 secondes pour toi : $short');
  });

  test('today is kept before the time, dropped once played', () {
    List<QuizReminder> plan({required bool played}) => QuizReminderPlan.plan(
      now: monday,
      minutesOfDay: 20 * 60 + 30,
      moment: ReminderMoment.soir,
      days: week(),
      todayPlayed: played,
      texts: texts,
    );
    expect(plan(played: false).first.at, DateTime(2026, 12, 14, 20, 30));
    expect(plan(played: false).first.id, 20000);
    expect(plan(played: true).first.at, DateTime(2026, 12, 15, 20, 30));
  });

  test('cards due that day: the revision text', () {
    final plan = QuizReminderPlan.plan(
      now: monday,
      minutesOfDay: 13 * 60,
      moment: ReminderMoment.midi,
      days: week(due: {0: 1, 1: 3}),
      todayPlayed: false,
      texts: texts,
    );
    expect(plan[0].title, '1 question à revoir');
    expect(plan[1].title, '3 questions à revoir');
    expect(plan[2].title, 'Une pause de 30 secondes ?');
  });

  test('a question too long for a taste: the text without it', () {
    final plan = QuizReminderPlan.plan(
      now: monday,
      minutesOfDay: 13 * 60,
      moment: ReminderMoment.midi,
      days: week(),
      todayPlayed: true,
      texts: texts,
    );
    final wednesday = plan.firstWhere((r) => r.at.day == 16);
    expect(wednesday.body, "Ta question du jour t'attend.");
  });
}
