import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_motion.dart';
import 'card_turn.dart';
import 'quiz_text_styles.dart';

/// How far a player is in the verses to leaf through: a bar for each, green
/// up to the one on screen.
class VerseLeafProgress extends StatelessWidget {
  const VerseLeafProgress({
    super.key,
    required this.current,
    required this.total,
  });

  /// From 1.
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Row(
      spacing: total > 12 ? 3 : 5,
      children: [
        for (var i = 1; i <= total; i++)
          Expanded(
            child: AnimatedContainer(
              duration: QuizMotion.reveal,
              height: 5,
              decoration: BoxDecoration(
                color: i <= current ? c.green : c.leaf.track,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    );
  }
}

/// A verse shown alone, on the first leaf of a pile: its number in a star,
/// its text, then its translation, inside a gold frame. Takes all the room
/// it is given; a long verse scrolls inside.
class VerseLeaf extends StatelessWidget {
  const VerseLeaf({
    super.key,
    required this.surah,
    required this.ayah,
    required this.translation,
    this.note,
    this.left = 0,
  });

  final int surah;
  final int ayah;
  final String translation;

  /// Said under the translation.
  final String? note;

  /// Leaves still under this one; two at most are drawn.
  final int left;

  /// What each leaf of the pile shows of itself. Their room is kept when
  /// they are gone: the verse stays in place.
  static const double _step = 12;

  /// From the edge of the leaf to the gold line.
  static const double _inset = 13;

  /// The star with the number, centred on the top line.
  static const double _star = 53;

  @override
  Widget build(BuildContext context) {
    final leaf = QuizColors.of(context).leaf;

    Widget under(int depth, Color color) => Positioned(
      top: _step * (2 - depth),
      left: 16.0 * depth,
      right: 16.0 * depth,
      height: 60,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        if (left > 1) under(2, leaf.bottom),
        if (left > 0) under(1, leaf.under),
        CardTurn(
          index: ayah,
          inset: 16,
          rise: _step,
          top: 2 * _step,
          radius: 20,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2 * _step),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: leaf.paper,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F4A3A10),
                        offset: Offset(0, 8),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: CustomPaint(
                    painter: _FramePainter(line: leaf.frame, paper: leaf.paper),
                  ),
                ),
              ),
              Positioned(
                top: 2 * _step + _inset - _star / 2,
                left: 0,
                right: 0,
                height: _star,
                child: Center(child: _Number(ayah)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  _inset + 8,
                  2 * _step + _inset + _star / 2,
                  _inset + 8,
                  _inset + 10,
                ),
                child: _Content(
                  // Each verse starts at its top.
                  key: ValueKey('verse-$surah:$ayah'),
                  arabic: quran.getVerse(surah, ayah),
                  translation: translation,
                  note: note,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Number extends StatelessWidget {
  const _Number(this.ayah);

  final int ayah;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 28,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        '$ayah',
        textScaler: TextScaler.noScaling,
        style: QuizTextStyles.poppins(
          size: 17,
          weight: FontWeight.w700,
          height: 1.2,
          color: QuizColors.of(context).onHint,
        ),
      ),
    ),
  );
}

/// In the middle of the leaf, or from its top when it is too long.
class _Content extends StatelessWidget {
  const _Content({
    super.key,
    required this.arabic,
    required this.translation,
    required this.note,
  });

  final String arabic;
  final String translation;
  final String? note;

  /// Over which a text that scrolls fades at both ends.
  static const double _fade = 14;

  /// A long verse is written smaller, to be read with less scrolling.
  double get _size => switch (arabic.length) {
    < 70 => 38,
    < 220 => 30,
    _ => 25,
  };

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) {
          final edge = math.min(_fade / math.max(bounds.height, 1), 0.5);
          return LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [
              Color(0x00000000),
              Color(0xFF000000),
              Color(0xFF000000),
              Color(0x00000000),
            ],
            stops: [0, edge, 1 - edge, 1],
          ).createShader(bounds);
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: _fade),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - 2 * _fade),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  arabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: QuizTextStyles.arabic(size: _size, color: c.ink),
                ),
                const SizedBox(height: 14),
                Center(
                  child: CustomPaint(
                    size: const Size(150, 16),
                    painter: _DividerPainter(c.leaf.frame),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  translation,
                  textAlign: TextAlign.center,
                  style: QuizTextStyles.poppins(
                    size: 15.5,
                    color: c.inkBody,
                    height: 1.5,
                  ),
                ),
                if (note case final note?) ...[
                  const SizedBox(height: 14),
                  Text(
                    note,
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 13.5,
                      color: c.inkSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The two squares of a star with eight points, [radius] from its centre to
/// a point: the one on its corner, then the one on its side.
(Path, Rect) _squares(Offset center, double radius) => (
  Path()..addPolygon([
    center.translate(0, -radius),
    center.translate(radius, 0),
    center.translate(0, radius),
    center.translate(-radius, 0),
  ], true),
  Rect.fromCircle(center: center, radius: radius * math.sqrt1_2),
);

/// Two gold lines, a star in each corner, and a larger one for the number.
class _FramePainter extends CustomPainter {
  const _FramePainter({required this.line, required this.paper});

  final Color line;
  final Color paper;

  /// Between the outer line and the inner one.
  static const double _gap = 6;
  static const double _corner = 10;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = VerseLeaf._inset;
    final outer = (Offset.zero & size).deflate(inset);
    if (outer.width <= 4 * _corner || outer.height <= 4 * _corner) return;
    Paint stroke(double width, [double alpha = 1]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = line.withValues(alpha: alpha);
    final fill = Paint()..color = paper;

    canvas
      ..drawRect(outer, stroke(1.4))
      ..drawRect(outer.deflate(_gap), stroke(1.4, 0.3));

    final stars = outer.deflate(_corner - 0.5);
    for (final center in [
      stars.topLeft,
      stars.topRight,
      stars.bottomLeft,
      stars.bottomRight,
    ]) {
      final (tilted, straight) = _squares(center, _corner);
      canvas
        // The lines stop before the star, and their corner is hidden.
        ..drawRect(Rect.fromCircle(center: center, radius: _corner + 3), fill)
        ..drawPath(tilted, stroke(1.2))
        ..drawRect(straight, stroke(1.2));
    }

    final (tilted, straight) = _squares(
      outer.topCenter,
      VerseLeaf._star / 2 - 1.5,
    );
    canvas
      ..drawPath(tilted, fill)
      ..drawPath(tilted, stroke(2.4))
      ..drawRect(straight, fill)
      ..drawRect(straight, stroke(2.4));
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.line != line || old.paper != paper;
}

/// A small star between two lines.
class _DividerPainter extends CustomPainter {
  const _DividerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final (tilted, straight) = _squares(center, size.height / 2);
    final fill = Paint()..color = color;
    final line = Paint()
      ..strokeWidth = 1
      ..color = color.withValues(alpha: 0.6);
    canvas
      ..drawPath(tilted, fill)
      ..drawRect(straight, fill)
      ..drawLine(
        Offset(0, center.dy),
        Offset(center.dx - size.height / 2 - 10, center.dy),
        line,
      )
      ..drawLine(
        Offset(center.dx + size.height / 2 + 10, center.dy),
        Offset(size.width, center.dy),
        line,
      );
  }

  @override
  bool shouldRepaint(_DividerPainter old) => old.color != color;
}
