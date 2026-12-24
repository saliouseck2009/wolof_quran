import 'package:intl/intl.dart';

import '../../../core/reading/local_date.dart';

// The dates and sizes of the quiz, in the language of its texts
// (`QuizTexts.language`), which is not always the one of the app.

/// A day less than a week away, before or after [today], as a weekday name
/// (« mardi »), a farther one as a date (« 3 décembre »), for the `{jour}`
/// of the revision texts.
String quizDayName(LocalDate day, LocalDate today, String language) =>
    day.daysUntil(today).abs() < 7
    ? quizWeekday(day, language)
    : quizDate(day.toDateTime(), language);

/// « mardi ».
String quizWeekday(LocalDate day, String language) =>
    DateFormat.EEEE(language).format(day.toDateTime());

/// « MAR », on a calendar sheet.
String quizWeekdayShort(LocalDate day, String language) => DateFormat.E(
  language,
).format(day.toDateTime()).replaceAll('.', '').toUpperCase();

/// « M », above a column of the calendar.
String quizWeekdayLetter(DateTime day, String language) =>
    DateFormat('EEEEE', language).format(day).toUpperCase();

/// The letters of a week, from Monday to Sunday.
List<String> quizWeekLetters(String language) => [
  // Monday 5 January 2026 and the days after it.
  for (var i = 0; i < 7; i++)
    quizWeekdayLetter(DateTime(2026, 1, 5 + i), language),
];

/// « 11 novembre », "November 11".
String quizDate(DateTime day, String language) =>
    DateFormat.MMMMd(language).format(day);

/// « jeudi 26 novembre », "Thursday, November 26".
String quizDateWithWeekday(LocalDate day, String language) =>
    DateFormat.MMMMEEEEd(language).format(day.toDateTime());

/// The date at the top of the question of the day: « Jeudi 26 novembre ».
String quizFullDay(LocalDate day, String language) {
  final text = quizDateWithWeekday(day, language);
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

/// The start of a chart: « 14 nov. ».
String quizShortDay(LocalDate day, String language) =>
    DateFormat.MMMd(language).format(day.toDateTime());

/// « novembre 2026 ».
String quizMonth(DateTime month, String language) =>
    DateFormat.yMMMM(language).format(month);

/// « 21 – 27 novembre », « 30 novembre – 6 décembre », "November 21 – 27".
String quizDateRange(LocalDate from, LocalDate to, String language) {
  final start = quizDate(from.toDateTime(), language);
  final end = quizDate(to.toDateTime(), language);
  if (from.month != to.month) return '$start – $end';
  return language == 'en' ? '$start – ${to.day}' : '${from.day} – $end';
}

/// « 9,4 », "9.4": decimal megabytes with one decimal, as in the mockups
/// (9 381 600 bytes).
String quizMegabyteNumber(int bytes, String language) =>
    NumberFormat('0.0', language).format(bytes / 1000000);
