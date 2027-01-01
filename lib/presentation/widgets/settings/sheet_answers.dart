import 'package:flutter/material.dart';

/// The two answers to a question asked in a settings sheet. The yes stands
/// out; the no keeps the same size and a readable outline, so that refusing
/// stays as easy as agreeing.
class SheetAnswers extends StatelessWidget {
  const SheetAnswers({
    super.key,
    required this.yes,
    required this.no,
    required this.onAnswer,
  });

  final String yes;
  final String no;
  final ValueChanged<bool> onAnswer;

  static const Size _size = Size.fromHeight(52);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: _size,
            shape: const StadiumBorder(),
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          onPressed: () => onAnswer(true),
          child: Text(yes),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: _size,
            shape: const StadiumBorder(),
            foregroundColor: colorScheme.onSurface,
            side: BorderSide(color: colorScheme.outline),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          onPressed: () => onAnswer(false),
          child: Text(no),
        ),
      ],
    );
  }
}
