import 'package:flutter/material.dart';

import 'quiz_text_styles.dart';

/// The Arabic name of a story, always whole: a long one gets smaller
/// instead of being cut or taking the place of the texts beside it.
class ArabicName extends StatelessWidget {
  final String name;
  final double size;
  final Color color;

  /// Widest place it may take in a row; its parent decides otherwise.
  final double maxWidth;

  /// One word per line, for a square or round place.
  final bool stacked;
  final double height;
  final TextScaler? textScaler;
  final Alignment alignment;

  const ArabicName(
    this.name, {
    required this.size,
    required this.color,
    this.maxWidth = double.infinity,
    this.stacked = false,
    this.height = 1.3,
    this.textScaler,
    this.alignment = Alignment.center,
    super.key,
  });

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(
        stacked ? name.replaceAll(' ', '\n') : name,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        textScaler: textScaler,
        style: QuizTextStyles.arabic(
          size: size,
          color: color,
        ).copyWith(height: height),
      ),
    ),
  );
}
