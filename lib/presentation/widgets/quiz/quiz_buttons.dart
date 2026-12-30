import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// Colours of a [QuizPrimaryButton].
enum QuizButtonTone { green, gold, success, error, revision }

/// A full-width button in relief (a solid shadow under it), as in the
/// mockups: 56 high, radius 18, the shadow drops when pressed.
class QuizPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final QuizButtonTone tone;
  final IconData? icon;

  const QuizPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = QuizButtonTone.green,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = QuizColors.of(context);
    final (background, shadow, foreground) = switch (tone) {
      QuizButtonTone.green => (
        colors.greenFill,
        colors.greenDark,
        colors.onFill,
      ),
      QuizButtonTone.gold => (
        colors.goldDeep,
        colors.goldShadow,
        colors.goldInk,
      ),
      QuizButtonTone.success => (
        colors.success,
        colors.successDeep,
        colors.onFill,
      ),
      QuizButtonTone.error => (colors.error, colors.errorDeep, colors.onFill),
      QuizButtonTone.revision => (
        colors.revisionHeader,
        colors.revisionHeaderEnd,
        colors.onFill,
      ),
    };
    return _Relief(
      onPressed: onPressed,
      background: background,
      shadow: shadow,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, color: foreground, size: 22),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(
                size: 17,
                weight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A light button in relief with only an icon, beside a
/// [QuizPrimaryButton].
class QuizIconButton extends StatelessWidget {
  final IconData icon;

  /// Read by a screen reader.
  final String label;
  final VoidCallback? onPressed;

  const QuizIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = QuizColors.of(context);
    return SizedBox(
      width: 60,
      child: _Relief(
        onPressed: onPressed,
        background: colors.surface,
        shadow: colors.border,
        child: Icon(
          icon,
          color: colors.greenInk,
          size: 24,
          semanticLabel: label,
        ),
      ),
    );
  }
}

class _Relief extends StatefulWidget {
  final VoidCallback? onPressed;
  final Color background;
  final Color shadow;
  final EdgeInsets padding;
  final Widget child;

  const _Relief({
    required this.onPressed,
    required this.background,
    required this.shadow,
    this.padding = EdgeInsets.zero,
    required this.child,
  });

  @override
  State<_Relief> createState() => _ReliefState();
}

class _ReliefState extends State<_Relief> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    const depth = 5.0;
    final drop = _pressed ? depth - 1 : 0.0;

    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTap: widget.onPressed,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Padding(
            padding: EdgeInsets.only(top: drop),
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: widget.padding,
              decoration: BoxDecoration(
                color: widget.background,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: widget.shadow,
                    offset: Offset(0, depth - drop),
                  ),
                ],
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// A plain text button (« Arrêter pour l'instant », « Retour au quiz »).
class QuizTextButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  const QuizTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = QuizColors.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: QuizTextStyles.poppins(
          size: 15,
          weight: FontWeight.w600,
          color: color ?? colors.inkSecondary,
        ),
      ),
    );
  }
}

/// The cream « coup de pouce » buttons (« Retirer une réponse »,
/// « Voir le verset »).
class QuizHintButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const QuizHintButton({super.key, required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = QuizColors.of(context);
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Material(
          // Filled enough to read as a button with no outline.
          color: colors.revisionBand,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onPressed,
            child: Container(
              constraints: const BoxConstraints(minHeight: 50),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              alignment: Alignment.center,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: QuizTextStyles.poppins(
                  size: 13.5,
                  weight: FontWeight.w700,
                  color: colors.onHint,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
