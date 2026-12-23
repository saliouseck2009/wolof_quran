import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// The gold coin of a medal with its ribbons and the Arabic name of the
/// story, as in FunMedUnlock and FunMedaille. [muted] draws a medal still
/// to win (pale, no ribbon colour).
class MedalCoin extends StatelessWidget {
  final String arabic;
  final double size;
  final bool muted;

  /// Surah number on a green pill, for a surah medal.
  final int? number;

  const MedalCoin({
    super.key,
    required this.arabic,
    this.size = 170,
    this.muted = false,
    this.number,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return SizedBox(
      width: size,
      height: size * 1.18,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: size * 0.72,
            child: CustomPaint(
              size: Size(size * 0.6, size * 0.42),
              painter: _RibbonPainter(
                color: muted ? c.track : const Color(0xFF2E7A5A),
                shadow: muted ? c.border : c.greenDark,
              ),
            ),
          ),
          CustomPaint(
            size: Size.square(size),
            painter: _CoinPainter(muted: muted ? c.mutedCoin : null),
          ),
          SizedBox(
            width: size,
            height: size,
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(size * 0.2),
                child: FittedBox(
                  child: Text(
                    arabic,
                    textDirection: TextDirection.rtl,
                    style: QuizTextStyles.arabic(
                      size: size * 0.3,
                      color: muted ? c.inkMuted : const Color(0xFF5A3A0A),
                    ).copyWith(height: 1.3),
                  ),
                ),
              ),
            ),
          ),
          if (number != null)
            Positioned(
              top: size * 0.86,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: size * 0.1,
                  vertical: size * 0.015,
                ),
                decoration: BoxDecoration(
                  color: muted ? c.inkMuted : c.greenDark,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: c.goldSoft, width: size * 0.012),
                ),
                child: Text(
                  '$number',
                  textScaler: TextScaler.noScaling,
                  style: QuizTextStyles.poppins(
                    size: size * 0.085,
                    weight: FontWeight.w700,
                    color: c.onFill,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CoinPainter extends CustomPainter {
  /// The colours of a medal still to win, null for the gold ones.
  final (Color, Color, Color, Color)? muted;

  _CoinPainter({required this.muted});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final (rim, rimDark, faceStart, faceEnd) =
        muted ??
        const (
          Color(0xFFD9A43A),
          Color(0xFFB8861A),
          Color(0xFFFBE7A6),
          Color(0xFFE8B83A),
        );

    canvas.drawCircle(
      center.translate(0, radius * 0.06),
      radius,
      Paint()..color = rimDark,
    );
    canvas.drawCircle(center, radius, Paint()..color = rim);
    // Ridged edge.
    final ridge = Paint()
      ..color = rimDark
      ..strokeWidth = radius * 0.035
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 48; i++) {
      final angle = i * 2 * math.pi / 48;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * radius * 0.86,
        center + direction * radius * 0.97,
        ridge,
      );
    }
    final faceRect = Rect.fromCircle(center: center, radius: radius * 0.8);
    canvas.drawCircle(
      center,
      radius * 0.8,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [faceStart, faceEnd],
        ).createShader(faceRect),
    );
    canvas.drawCircle(
      center,
      radius * 0.72,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.015
        ..color = rimDark.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(_CoinPainter oldDelegate) => oldDelegate.muted != muted;
}

class _RibbonPainter extends CustomPainter {
  final Color color;
  final Color shadow;

  _RibbonPainter({required this.color, required this.shadow});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Path tail(double left) => Path()
      ..moveTo(left, 0)
      ..lineTo(left + w * 0.32, 0)
      ..lineTo(left + w * 0.32, h)
      ..lineTo(left + w * 0.16, h * 0.78)
      ..lineTo(left, h)
      ..close();
    canvas.drawPath(tail(w * 0.04), Paint()..color = shadow);
    canvas.drawPath(tail(w * 0.64), Paint()..color = shadow);
    canvas.drawPath(tail(w * 0.08), Paint()..color = color);
    canvas.drawPath(tail(w * 0.6), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RibbonPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.shadow != shadow;
}

/// Gold rays and a few confetti behind a medal.
class MedalRays extends StatelessWidget {
  final Widget child;

  const MedalRays({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _RaysPainter(), child: child);
  }
}

class _RaysPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final length = size.longestSide;
    final paint = Paint()..color = const Color(0x22E8B83A);
    for (var i = 0; i < 24; i++) {
      if (i.isOdd) continue;
      final a = i * 2 * math.pi / 24;
      final b = (i + 1) * 2 * math.pi / 24;
      canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy)
          ..lineTo(
            center.dx + math.cos(a) * length,
            center.dy + math.sin(a) * length,
          )
          ..lineTo(
            center.dx + math.cos(b) * length,
            center.dy + math.sin(b) * length,
          )
          ..close(),
        paint,
      );
    }
    const confetti = [
      (0.18, 0.16, Color(0xFFE8B83A)),
      (0.82, 0.22, Color(0xFF2E7A5A)),
      (0.12, 0.38, Color(0xFFE8B83A)),
      (0.88, 0.45, Color(0xFFF2D27A)),
      (0.25, 0.62, Color(0xFF2E7A5A)),
      (0.72, 0.66, Color(0xFFE8B83A)),
    ];
    _paintConfetti(canvas, size, confetti);
  }

  @override
  bool shouldRepaint(_RaysPainter oldDelegate) => false;
}

/// A few confetti on both sides of a surah that joins the collection. No
/// rays: they are kept for the medals.
class SurahConfetti extends StatelessWidget {
  final Widget child;

  const SurahConfetti({super.key, required this.child});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: CustomPaint(
      painter: _ConfettiPainter(),
      child: Center(child: child),
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => _paintConfetti(canvas, size, const [
    (0.08, 0.08, Color(0xFFF6D06A)),
    (0.90, 0.05, Color(0xFFF2A07B)),
    (0.95, 0.40, Color(0xFFF2A07B)),
    (0.17, 0.48, Color(0xFF7CC4A4)),
    (0.82, 0.66, Color(0xFFF6D06A)),
    (0.03, 0.86, Color(0xFFF6D06A)),
  ]);

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) => false;
}

void _paintConfetti(
  Canvas canvas,
  Size size,
  List<(double, double, Color)> confetti,
) {
  for (final (x, y, color) in confetti) {
    canvas.save();
    canvas.translate(size.width * x, size.height * y);
    canvas.rotate(x * 3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-5, -3, 10, 6),
        const Radius.circular(2),
      ),
      Paint()..color = color,
    );
    canvas.restore();
  }
}
