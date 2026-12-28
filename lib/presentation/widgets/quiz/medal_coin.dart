import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_motion.dart';
import 'quiz_stage.dart';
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

  /// Comes spinning on a [QuizStage].
  final bool spins;

  const MedalCoin({
    super.key,
    required this.arabic,
    this.size = 170,
    this.muted = false,
    this.number,
    this.spins = false,
  });

  /// Whole turns before it stops on its face.
  static const int _turns = 2;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final scope = spins ? QuizStageScope.moving(context) : null;
    final name = SizedBox(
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
    );
    final disc = CustomPaint(
      size: Size.square(size),
      painter: _CoinPainter(muted: muted ? c.mutedCoin : null),
    );
    final coin = SizedBox(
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
          if (scope == null) ...[
            disc,
            name,
          ] else
            _Spinning(
              progress: scope.part(Duration.zero, _spin),
              turns: _turns,
              back: disc,
              name: name,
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
                    // The muted pill is light in the dark theme.
                    color: muted ? c.surface : c.onFill,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (scope == null) return coin;
    return ScaleTransition(
      scale: scope
          .part(Duration.zero, _spin ~/ 2, curve: QuizMotion.bounce)
          .drive(Tween(begin: 0.2, end: 1)),
      child: coin,
    );
  }

  static const Duration _spin = Duration(milliseconds: 1100);
}

/// The disc turns on itself. Its back has no name: an Arabic text is never
/// shown the wrong way round.
class _Spinning extends StatelessWidget {
  const _Spinning({
    required this.progress,
    required this.turns,
    required this.back,
    required this.name,
  });

  final Animation<double> progress;
  final int turns;
  final Widget back;
  final Widget name;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    builder: (_, _) {
      final angle = (1 - progress.value) * turns * 2 * math.pi;
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateY(angle),
        child: Stack(
          children: [
            back,
            Opacity(opacity: math.cos(angle) > 0 ? 1 : 0, child: name),
          ],
        ),
      );
    },
  );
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

/// Gold rays and a few confetti behind a medal. Around a [QuizStage] that
/// shows a new medal ([opens]), the rays open and confetti fall.
class MedalRays extends StatelessWidget {
  final Widget child;
  final bool opens;

  const MedalRays({super.key, required this.child, this.opens = false});

  static const _confetti = [
    (0.18, 0.16, Color(0xFFE8B83A)),
    (0.82, 0.22, Color(0xFF2E7A5A)),
    (0.12, 0.38, Color(0xFFE8B83A)),
    (0.88, 0.45, Color(0xFFF2D27A)),
    (0.25, 0.62, Color(0xFF2E7A5A)),
    (0.72, 0.66, Color(0xFFE8B83A)),
  ];

  @override
  Widget build(BuildContext context) {
    final scope = opens ? QuizStageScope.moving(context) : null;
    final confetti = QuizConfetti(
      resting: _confetti,
      falls: opens,
      after: const Duration(milliseconds: 500),
      child: child,
    );
    return CustomPaint(
      painter: _RaysPainter(
        scope?.part(
              const Duration(milliseconds: 350),
              const Duration(milliseconds: 800),
            ) ??
            kAlwaysCompleteAnimation,
      ),
      child: confetti,
    );
  }
}

class _RaysPainter extends CustomPainter {
  _RaysPainter(this.opening) : super(repaint: opening);

  final Animation<double> opening;

  @override
  void paint(Canvas canvas, Size size) {
    if (opening.value == 0) return;
    final center = Offset(size.width / 2, size.height * 0.42);
    final length = size.longestSide * opening.value;
    // They turn a little while they open.
    final turned = (opening.value - 1) * 0.5;
    final paint = Paint()..color = const Color(0x22E8B83A);
    for (var i = 0; i < 24; i += 2) {
      final a = turned + i * 2 * math.pi / 24;
      final b = turned + (i + 1) * 2 * math.pi / 24;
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
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.opening != opening;
}

/// A few confetti on both sides of a surah that joins the collection, or of
/// a record. No rays: they are kept for the medals.
class SurahConfetti extends StatelessWidget {
  final Widget child;

  /// They fall on a [QuizStage]: only for what is rare.
  final bool falls;

  /// False until it is known whether they fall.
  final bool shown;

  const SurahConfetti({
    super.key,
    required this.child,
    this.falls = false,
    this.shown = true,
  });

  static const _confetti = [
    (0.08, 0.08, Color(0xFFF6D06A)),
    (0.90, 0.05, Color(0xFFF2A07B)),
    (0.95, 0.40, Color(0xFFF2A07B)),
    (0.17, 0.48, Color(0xFF7CC4A4)),
    (0.82, 0.66, Color(0xFFF6D06A)),
    (0.03, 0.86, Color(0xFFF6D06A)),
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: QuizConfetti(
      falls: falls,
      resting: shown ? _confetti : const [],
      child: Center(child: child),
    ),
  );
}

/// Confetti behind [child]: those of [resting] stay, at a share of the
/// width and of the height. When it [falls] on a [QuizStage], they come from
/// the top with many others, which go through.
class QuizConfetti extends StatelessWidget {
  const QuizConfetti({
    super.key,
    required this.resting,
    required this.child,
    this.falls = false,
    this.after = Duration.zero,
  });

  final List<(double, double, Color)> resting;
  final bool falls;

  /// Before the first one falls.
  final Duration after;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = falls ? QuizStageScope.moving(context) : null;
    return CustomPaint(
      painter: _ConfettiPainter(
        resting: resting,
        falling:
            scope?.part(after, scope.duration - after, curve: Curves.linear) ??
            kAlwaysCompleteAnimation,
      ),
      child: child,
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.resting, required this.falling})
    : super(repaint: falling);

  final List<(double, double, Color)> resting;
  final Animation<double> falling;

  static const _colors = [
    Color(0xFFE8B83A),
    Color(0xFF2E7A5A),
    Color(0xFFF2D27A),
    Color(0xFFF2A07B),
    Color(0xFF7CC4A4),
  ];

  /// Those that go through: where, when, how fast, how much they turn.
  /// Always the same ones: nothing to draw lots for at each frame.
  static final List<(double, double, double, double)> _passing = () {
    final random = math.Random(7);
    return [
      for (var i = 0; i < 34; i++)
        (
          random.nextDouble(),
          random.nextDouble() * 0.45,
          0.45 + random.nextDouble() * 0.1,
          4 + random.nextDouble() * 8,
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = falling.value;
    if (t == 0) return;
    for (final (i, (x, y, color)) in resting.indexed) {
      final fall = Curves.easeOutCubic.transform(
        ((t - i * 0.05) / 0.65).clamp(0.0, 1.0),
      );
      if (fall == 0) continue;
      _piece(
        canvas,
        Offset(size.width * x, size.height * (y * fall - 0.15 * (1 - fall))),
        x * 3 + (1 - fall) * 6,
        color,
      );
    }
    if (t == 1) return;
    for (final (i, (x, start, length, spin)) in _passing.indexed) {
      final fall = (t - start) / length;
      if (fall <= 0 || fall >= 1) continue;
      final color = _colors[i % _colors.length];
      _piece(
        canvas,
        Offset(
          size.width * (x + 0.04 * math.sin(fall * spin)),
          size.height * (1.1 * fall * (0.6 + 0.4 * fall) - 0.05),
        ),
        fall * spin,
        fall < 0.75
            ? color
            : color.withValues(alpha: (1 - (fall - 0.75) / 0.25)),
      );
    }
  }

  void _piece(Canvas canvas, Offset at, double angle, Color color) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(angle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-5, -3, 10, 6),
        const Radius.circular(2),
      ),
      Paint()..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) =>
      old.falling != falling || old.resting != resting;
}
