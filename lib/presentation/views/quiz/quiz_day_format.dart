import 'package:intl/intl.dart';

import '../../../core/reading/local_date.dart';

/// A day less than a week away, before or after [today], as a weekday name
/// (« mardi »), a farther one as a date (« 3 décembre »), for the `{jour}`
/// of the revision texts.
String quizDayName(LocalDate day, LocalDate today, {String locale = 'fr'}) {
  final distance = day.daysUntil(today).abs();
  final pattern = distance < 7 ? 'EEEE' : 'd MMMM';
  return DateFormat(pattern, locale).format(day.toDateTime());
}

/// The date at the top of the question of the day: « Jeudi 26 novembre ».
String quizFullDay(LocalDate day, {String locale = 'fr'}) {
  final text = DateFormat('EEEE d MMMM', locale).format(day.toDateTime());
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

/// The start of a chart: « 14 nov. ».
String quizShortDay(LocalDate day, {String locale = 'fr'}) =>
    DateFormat('d MMM', locale).format(day.toDateTime());
