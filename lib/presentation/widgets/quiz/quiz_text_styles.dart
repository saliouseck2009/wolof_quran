import 'package:flutter/material.dart';

/// Text styles of the quiz mockups: Poppins for the Latin text, the app's
/// `Hafs` font for Arabic (the mockups use Amiri).
class QuizTextStyles {
  const QuizTextStyles._();

  static TextStyle poppins({
    double size = 16,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
  }) => TextStyle(
    fontFamily: 'Poppins',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    decoration: decoration,
    decorationColor: color,
  );

  static TextStyle arabic({double size = 28, Color? color}) =>
      TextStyle(fontFamily: 'Hafs', fontSize: size, color: color, height: 1.6);
}

/// French text whose « ? », « ! », « : », « ; », quotes and units never go
/// alone to the next line: the space before them does not break.
String frenchSpaces(String text) => text
    .replaceAllMapped(RegExp(r' ([?!:;»])'), (m) => '\u00A0${m[1]}')
    .replaceAll('« ', '«\u00A0')
    .replaceAllMapped(
      RegExp(r'(\d) (s|min)\b', caseSensitive: false),
      (m) => '${m[1]}\u00A0${m[2]}',
    );
