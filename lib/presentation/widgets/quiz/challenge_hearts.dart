import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_motion.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import 'quiz_effects.dart';

/// The lives of a challenge: full hearts, then outlined ones.
class ChallengeHearts extends StatelessWidget {
  const ChallengeHearts({
    super.key,
    required this.left,
    required this.total,
    required this.texts,
    this.size = 26,
    this.raised = false,
  });

  final int left;
  final int total;
  final QuizTexts texts;
  final double size;

  /// The hearts in the middle are larger and higher (the start page).
  final bool raised;

  bool _isRaised(int i) => raised && total > 2 && i > 0 && i < total - 1;

  @override
  Widget build(BuildContext context) => Semantics(
    label: texts.of(QuizTextKeys.defiViesDescription, {
      'n': left,
      'total': total,
    }),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: raised
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.center,
      children: [
        for (var i = 0; i < total; i++)
          Padding(
            padding: EdgeInsets.fromLTRB(
              size * 0.1,
              0,
              size * 0.1,
              _isRaised(i) ? size * 0.25 : 0,
            ),
            child: _Heart(
              full: i < left,
              size: _isRaised(i) ? size * 1.3 : size,
            ),
          ),
      ],
    ),
  );
}

/// A life: it breaks in two when it is lost.
class _Heart extends StatelessWidget {
  const _Heart({required this.full, required this.size});

  final bool full;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = QuizColors.of(context).heart;
    return QuizOnChange(
      value: full,
      when: (_, after) => after == false,
      duration: QuizMotion.count,
      builder: (_, animation) => AnimatedBuilder(
        animation: animation,
        child: Icon(
          full ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: color,
          size: size,
        ),
        builder: (_, child) => Stack(
          clipBehavior: Clip.none,
          children: [
            child!,
            if (animation.value > 0)
              for (final side in const [-1, 1])
                _half(side, color, animation.value),
          ],
        ),
      ),
    );
  }

  /// First a crack, then each half falls on its side.
  Widget _half(int side, Color color, double t) {
    final fall = const Interval(0.25, 1, curve: Curves.easeIn).transform(t);
    return Transform.translate(
      offset: Offset(side * size * (0.05 + 0.35 * fall), size * 0.7 * fall),
      child: Transform.rotate(
        angle: side * (0.1 + 0.7 * fall),
        child: Opacity(
          opacity: 1 - fall,
          child: ClipPath(
            clipper: _CrackClipper(side),
            child: Icon(Icons.favorite_rounded, color: color, size: size),
          ),
        ),
      ),
    );
  }
}

/// The left (-1) or the right (1) of a zigzag from top to bottom.
class _CrackClipper extends CustomClipper<Path> {
  const _CrackClipper(this.side);

  final int side;

  static const _crack = [0.5, 0.42, 0.58, 0.44, 0.56, 0.5];

  @override
  Path getClip(Size size) {
    final edge = side < 0 ? 0.0 : size.width;
    final path = Path()..moveTo(edge, 0);
    for (final (i, x) in _crack.indexed) {
      path.lineTo(x * size.width, i * size.height / (_crack.length - 1));
    }
    return path
      ..lineTo(edge, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_CrackClipper old) => old.side != side;
}

/// The red « -1 » next to the hearts after a mistake.
class LostLifeBadge extends StatelessWidget {
  /// Under a white text, readable in both themes.
  static const Color _red = Color(0xFFD5453A);

  const LostLifeBadge({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: _red,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '-1',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: QuizColors.of(context).onFill,
        ),
      ),
    ),
  );
}
