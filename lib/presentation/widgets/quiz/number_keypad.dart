import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_effects.dart';
import 'quiz_text_styles.dart';

/// Types a number from 1 to [max]. Its own keys, always on screen: the
/// keyboard of the phone would hide the question.
class NumberKeypad extends StatefulWidget {
  const NumberKeypad({
    super.key,
    required this.max,
    required this.hint,
    required this.eraseLabel,
    required this.submitLabel,
    required this.onSubmit,
  });

  final int max;

  /// Shown until a digit is typed.
  final String hint;
  final String eraseLabel;
  final String submitLabel;

  /// Null while an answer is recorded.
  final ValueChanged<int>? onSubmit;

  @override
  State<NumberKeypad> createState() => _NumberKeypadState();
}

class _NumberKeypadState extends State<NumberKeypad> {
  int? _value;

  /// A digit that would leave the range does nothing.
  void _type(int digit) {
    final next = (_value ?? 0) * 10 + digit;
    if (next >= 1 && next <= widget.max) setState(() => _value = next);
  }

  void _erase() {
    final value = _value;
    if (value == null) return;
    setState(() => _value = value < 10 ? null : value ~/ 10);
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final value = _value;
    final submit = widget.onSubmit;
    final ready = value != null && submit != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Container(
            key: const ValueKey('number-typed'),
            constraints: const BoxConstraints(minHeight: 64),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: value == null ? c.border : c.green,
                width: 2,
              ),
            ),
            child: QuizHop(
              value: value,
              when: (_, after) => after != null,
              child: Text(
                value == null ? widget.hint : '$value',
                textAlign: TextAlign.center,
                style: value == null
                    ? QuizTextStyles.poppins(size: 15, color: c.inkSecondary)
                    : QuizTextStyles.poppins(
                        size: 30,
                        weight: FontWeight.w800,
                        color: c.ink,
                      ),
              ),
            ),
          ),
        ),
        for (final row in const [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
        ])
          _row([
            for (final digit in row)
              _Key(
                key: ValueKey('digit-$digit'),
                label: '$digit',
                onTap: () => _type(digit),
              ),
          ]),
        _row([
          _Key(
            key: const ValueKey('digit-erase'),
            icon: Icons.backspace_outlined,
            label: widget.eraseLabel,
            onTap: value == null ? null : _erase,
          ),
          _Key(
            key: const ValueKey('digit-0'),
            label: '0',
            onTap: () => _type(0),
          ),
          _Key(
            key: const ValueKey('digit-submit'),
            icon: Icons.check_rounded,
            label: widget.submitLabel,
            main: true,
            onTap: ready ? () => submit(value) : null,
          ),
        ]),
      ],
    );
  }

  Widget _row(List<Widget> keys) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      children: [
        for (final (i, key) in keys.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: key),
        ],
      ],
    ),
  );
}

class _Key extends StatelessWidget {
  const _Key({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.main = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;

  /// The key that sends the answer.
  final bool main;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final enabled = onTap != null;
    final ink = !enabled
        ? c.inkMuted
        : main
        ? c.goldInk
        : c.ink;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: main && enabled ? c.gold : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: main && enabled ? c.goldDeep : c.border,
            width: 1.5,
          ),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          onTap: onTap,
          child: SizedBox(
            height: 54,
            child: Center(
              child: icon != null
                  ? Icon(icon, size: 24, color: ink)
                  : FittedBox(
                      child: Text(
                        label,
                        style: QuizTextStyles.poppins(
                          size: 22,
                          weight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
