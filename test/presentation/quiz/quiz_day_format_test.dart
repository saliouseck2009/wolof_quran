import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_day_format.dart';

void main() {
  setUpAll(() => initializeDateFormatting());

  const monday = LocalDate(2026, 12, 14);

  test('within a week, before or after: the weekday', () {
    expect(quizDayName(const LocalDate(2026, 12, 8), monday, 'fr'), 'mardi');
    expect(quizDayName(monday, monday, 'fr'), 'lundi');
    expect(quizDayName(const LocalDate(2026, 12, 15), monday, 'fr'), 'mardi');
    expect(
      quizDayName(const LocalDate(2026, 12, 20), monday, 'fr'),
      'dimanche',
    );
  });

  test('farther: the date', () {
    expect(
      quizDayName(const LocalDate(2026, 12, 3), monday, 'fr'),
      '3 décembre',
    );
    expect(quizDayName(const LocalDate(2027, 1, 4), monday, 'fr'), '4 janvier');
  });

  test('the letters of the week follow the language of the quiz', () {
    expect(quizWeekLetters('fr').join(), 'LMMJVSD');
    expect(quizWeekLetters('en').join(), 'MTWTFSS');
  });

  test('the dates follow the language of the quiz', () {
    const from = LocalDate(2026, 11, 21);
    const to = LocalDate(2026, 11, 27);
    const after = LocalDate(2026, 12, 6);
    expect(quizDateRange(from, to, 'fr'), '21 – 27 novembre');
    expect(quizDateRange(from, after, 'fr'), '21 novembre – 6 décembre');
    expect(quizDateRange(from, to, 'en'), 'November 21 – 27');
    expect(quizDateRange(from, after, 'en'), 'November 21 – December 6');
    expect(quizFullDay(to, 'fr'), 'Vendredi 27 novembre');
    expect(quizFullDay(to, 'en'), 'Friday, November 27');
    expect(quizShortDay(to, 'fr'), '27 nov.');
    expect(quizWeekdayShort(to, 'fr'), 'VEN');
    expect(quizWeekdayShort(to, 'en'), 'FRI');
    expect(quizMonth(DateTime(2026, 11), 'fr'), 'novembre 2026');
    expect(quizDayName(monday, monday, 'en'), 'Monday');
  });

  test('so do the numbers', () {
    expect(quizMegabyteNumber(9381600, 'fr'), '9,4');
    expect(quizMegabyteNumber(9381600, 'en'), '9.4');
    expect(quizMegabyteNumber(2000000, 'fr'), '2,0');
  });
}
