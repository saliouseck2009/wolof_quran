import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// Hudhud the hoopoe, the quiz mascot, redrawn from the SVG of the
/// mockups (viewBox 120 × 120).
class Hudhud extends StatelessWidget {
  final double size;

  const Hudhud({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Hudhud, la huppe',
      child: CustomPaint(size: Size.square(size), painter: _HudhudPainter()),
    );
  }
}

class _HudhudPainter extends CustomPainter {
  static const _dark = Color(0xFF2B2B2B);
  static const _body = Color(0xFFE39A55);
  static const _crest = Color(0xFFE8964A);
  static const _head = Color(0xFFE8A35C);
  static const _beak = Color(0xFF3A2A1E);
  static const _white = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);
    final fill = Paint()..style = PaintingStyle.fill;
    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    Path poly(List<double> points, {double dx = 0, double dy = 0}) {
      final path = Path()..moveTo(points[0] + dx, points[1] + dy);
      for (var i = 2; i < points.length; i += 2) {
        path.lineTo(points[i] + dx, points[i + 1] + dy);
      }
      return path..close();
    }

    // Tail.
    canvas.drawPath(
      poly([30, 92, 8, 104, 12, 96, 4, 92, 28, 84]),
      fill..color = _dark,
    );
    // Body.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(54, 80), width: 56, height: 44),
      fill..color = _body,
    );
    // Wing.
    canvas.drawPath(
      Path()
        ..moveTo(32, 76)
        ..quadraticBezierTo(50, 60, 72, 78)
        ..quadraticBezierTo(58, 100, 34, 92)
        ..close(),
      fill..color = _dark,
    );
    canvas.drawPath(
      Path()
        ..moveTo(38, 80)
        ..quadraticBezierTo(50, 72, 64, 82),
      stroke(_white, 3),
    );
    canvas.drawPath(
      Path()
        ..moveTo(38, 88)
        ..quadraticBezierTo(50, 80, 62, 90),
      stroke(_white, 3),
    );
    // Crest, around (62, 44).
    const feathers = [
      [0.0, 0.0, -14.0, -30.0, -6.0, -31.0],
      [0.0, 0.0, -4.0, -34.0, 4.0, -34.0],
      [0.0, 0.0, 8.0, -32.0, 14.0, -28.0],
      [0.0, 0.0, 18.0, -24.0, 22.0, -18.0],
    ];
    const tips = [
      [-14.0, -30.0, -6.0, -31.0, -8.0, -25.0, -13.0, -25.0],
      [-4.0, -34.0, 4.0, -34.0, 3.0, -28.0, -3.0, -28.0],
      [8.0, -32.0, 14.0, -28.0, 11.0, -24.0, 7.0, -27.0],
      [18.0, -24.0, 22.0, -18.0, 18.0, -16.0, 16.0, -21.0],
    ];
    for (final feather in feathers) {
      canvas.drawPath(poly(feather, dx: 62, dy: 44), fill..color = _crest);
    }
    for (final tip in tips) {
      canvas.drawPath(poly(tip, dx: 62, dy: 44), fill..color = _dark);
    }
    // Head, beak, eye, legs.
    canvas.drawCircle(const Offset(64, 52), 17, fill..color = _head);
    canvas.drawPath(
      Path()
        ..moveTo(78, 52)
        ..quadraticBezierTo(96, 54, 110, 66),
      stroke(_beak, 4),
    );
    canvas.drawCircle(const Offset(69, 49), 5.5, fill..color = _white);
    canvas.drawCircle(const Offset(70.5, 49), 3, fill..color = _dark);
    final legs = stroke(_beak, 3);
    canvas.drawLine(const Offset(46, 100), const Offset(44, 110), legs);
    canvas.drawLine(const Offset(58, 101), const Offset(60, 110), legs);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Hudhud with a speech bubble (bilan, empty states).
class HudhudBubble extends StatelessWidget {
  final String text;

  const HudhudBubble({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Hudhud(size: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: QuizTextStyles.poppins(
                size: 14,
                color: c.ink,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
