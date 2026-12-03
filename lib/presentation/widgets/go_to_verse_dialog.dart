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
  return showDialog<int>(
    context: context,
    builder: (context) => _GoToVerseDialog(surahNumber: surahNumber),
  );
}

class _GoToVerseDialog extends StatefulWidget {
  const _GoToVerseDialog({required this.surahNumber});

  final int surahNumber;

  @override
  State<_GoToVerseDialog> createState() => _GoToVerseDialogState();
}

class _GoToVerseDialogState extends State<_GoToVerseDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _showError = false;

  int get _verseCount => quran.getVerseCount(widget.surahNumber);

  int? get _verse {
    final value = int.tryParse(_controller.text.trim());
    if (value == null || value < 1 || value > _verseCount) return null;
    return value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final verse = _verse;
    if (verse == null) {
      setState(() => _showError = true);
      return;
    }
    Navigator.of(context).pop(verse);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(localizations.goToVerse),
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
          labelText: localizations.goToVerseField(_verseCount),
          errorText: _showError
              ? localizations.goToVerseInvalid(_verseCount)
              : null,
        ),
        onChanged: (_) {
          if (_showError) setState(() => _showError = false);
        },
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
