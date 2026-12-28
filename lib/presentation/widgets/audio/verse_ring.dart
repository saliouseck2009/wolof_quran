import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Where the player is in the surah: one stroke for each verse, gold up to
/// the one being heard. The strokes of a long surah would touch each other:
/// it gets a single one, that grows.
class VerseRing extends StatelessWidget {
  const VerseRing({
    super.key,
    required this.verse,
    required this.count,
    required this.size,
    required this.color,
    required this.trackColor,
    required this.child,
  });

  /// Beyond this many verses, a single stroke.
  static const int mostStrokes = 60;

  /// 0 during the introduction of the surah.
  final int verse;
  final int count;
  final double size;
  final Color color;
  final Color trackColor;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _VerseRingPainter(
        verse: verse,
        count: count,
        color: color,
        trackColor: trackColor,
      ),
      child: Center(
        child: SizedBox(width: size * 0.66, child: child),
      ),
    ),
  );
}

class _VerseRingPainter extends CustomPainter {
  const _VerseRingPainter({
    required this.verse,
    required this.count,
    required this.color,
    required this.trackColor,
  });

  static const double _width = 7;
  static const double _gap = 5;

  final int verse;
  final int count;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (size.shortestSide - _width) / 2;
    final circle = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: radius,
    );
    Paint stroke(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = _width;

    const top = -math.pi / 2;
    if (count < 2 || count > VerseRing.mostStrokes) {
      canvas.drawArc(circle, 0, 2 * math.pi, false, stroke(trackColor));
      final heard = count < 1 ? 0.0 : (verse / count).clamp(0.0, 1.0);
      if (heard > 0) {
        canvas.drawArc(circle, top, 2 * math.pi * heard, false, stroke(color));
      }
      return;
    }
    final step = 2 * math.pi / count;
    // The round ends go past the arc, by half its width on each side.
    final gap = math.min((_width + _gap) / radius, step * 0.9);
    for (var i = 0; i < count; i++) {
      canvas.drawArc(
        circle,
        top + i * step + gap / 2,
        step - gap,
        false,
        stroke(i < verse ? color : trackColor),
      );
    }
  }

  @override
  bool shouldRepaint(_VerseRingPainter oldDelegate) =>
      oldDelegate.verse != verse ||
      oldDelegate.count != count ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}
