import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';

/// The wave of a sound, green up to where it was heard. Always the same
/// one: it shows the time, not the voice.
class QuizWave extends StatelessWidget {
  const QuizWave({
    super.key,
    required this.progress,
    required this.height,
    this.inactive,
  });

  /// From 0 to 1.
  final double progress;
  final double height;

  /// The part still to hear, when [QuizColors.track] is too pale around.
  final Color? inactive;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return CustomPaint(
      size: Size(double.infinity, height),
      painter: _WavePainter(
        progress: progress,
        active: c.green,
        inactive: inactive ?? c.track,
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter({
    required this.progress,
    required this.active,
    required this.inactive,
  });

  final double progress;
  final Color active;
  final Color inactive;

  @override
  void paint(Canvas canvas, Size size) {
    // Fewer lines in a narrow place, rather than all of them squeezed.
    final count = (size.width / 2.8).floor().clamp(1, 36);
    final gap = size.width / count;
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final wave =
          (math.sin(i * 1.7).abs() * 0.6 + math.sin(i * 0.43).abs() * 0.4)
              .clamp(0.18, 1.0);
      final height = size.height * 0.15 + wave * size.height * 0.8;
      final x = gap * (i + 0.5);
      paint.color = i < progress * count ? active : inactive;
      paint.strokeWidth = math.min(5, gap * 0.55);
      canvas.drawLine(
        Offset(x, (size.height - height) / 2),
        Offset(x, (size.height + height) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) =>
      progress != oldDelegate.progress ||
      active != oldDelegate.active ||
      inactive != oldDelegate.inactive;
}
