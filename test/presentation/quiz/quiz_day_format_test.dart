import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_day_format.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  const monday = LocalDate(2026, 12, 14);

  test('within a week, before or after: the weekday', () {
    expect(quizDayName(const LocalDate(2026, 12, 8), monday), 'mardi');
    expect(quizDayName(monday, monday), 'lundi');
    expect(quizDayName(const LocalDate(2026, 12, 15), monday), 'mardi');
    expect(quizDayName(const LocalDate(2026, 12, 20), monday), 'dimanche');
  });

  test('farther: the date', () {
    expect(quizDayName(const LocalDate(2026, 12, 3), monday), '3 décembre');
    expect(quizDayName(const LocalDate(2027, 1, 4), monday), '4 janvier');
  });
}
