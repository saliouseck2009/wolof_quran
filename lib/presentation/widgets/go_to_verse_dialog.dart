import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;

import '../../l10n/generated/app_localizations.dart';

/// Asks for a verse number in [surahNumber] and returns it, or null when the
/// dialog is dismissed.
Future<int?> showGoToVerseDialog(
  BuildContext context, {
  required int surahNumber,
}) {
  final localizations = AppLocalizations.of(context)!;
  final verseCount = quran.getVerseCount(surahNumber);
  return _showGoToNumberDialog(
    context,
    title: localizations.goToVerse,
    field: localizations.goToVerseField(verseCount),
    invalid: localizations.goToVerseInvalid(verseCount),
    max: verseCount,
  );
}

/// Asks for a page of the Mushaf and returns it, or null when the dialog is
/// dismissed.
Future<int?> showGoToPageDialog(BuildContext context) {
  final localizations = AppLocalizations.of(context)!;
  return _showGoToNumberDialog(
    context,
    title: localizations.goToPage,
    field: localizations.goToPageField(quran.totalPagesCount),
    invalid: localizations.goToVerseInvalid(quran.totalPagesCount),
    max: quran.totalPagesCount,
  );
}

Future<int?> _showGoToNumberDialog(
  BuildContext context, {
  required String title,
  required String field,
  required String invalid,
  required int max,
}) => showDialog<int>(
  context: context,
  builder: (context) =>
      _GoToNumberDialog(title: title, field: field, invalid: invalid, max: max),
);

class _GoToNumberDialog extends StatefulWidget {
  const _GoToNumberDialog({
    required this.title,
    required this.field,
    required this.invalid,
    required this.max,
  });

  final String title;
  final String field;

  /// Under the field when the number is not between 1 and [max].
  final String invalid;
  final int max;

  @override
  State<_GoToNumberDialog> createState() => _GoToNumberDialogState();
}

class _GoToNumberDialogState extends State<_GoToNumberDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _showError = false;

  int? get _number {
    final value = int.tryParse(_controller.text.trim());
    if (value == null || value < 1 || value > widget.max) return null;
    return value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final number = _number;
    if (number == null) {
      setState(() => _showError = true);
      return;
    }
    Navigator.of(context).pop(number);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.go,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        decoration: InputDecoration(
          labelText: widget.field,
          errorMaxLines: 2,
          errorText: _showError ? widget.invalid : null,
        ),
        onChanged: (_) {
          if (_showError) setState(() => _showError = false);
        },
        // The keyboard stays there to correct a wrong number.
        onEditingComplete: () {},
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(localizations.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(localizations.goToVerseConfirm),
        ),
      ],
    );
  }
}
