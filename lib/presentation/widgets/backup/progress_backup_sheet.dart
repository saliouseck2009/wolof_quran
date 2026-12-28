import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/config/theme/readable_inks.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/services/backup_files.dart';
import '../../../domain/entities/backup/progress_backup.dart';
import '../../../domain/repositories/progress_backup_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';
import '../../app_restart.dart';
import '../../utils/reading_goal_formatting.dart';
import '../settings/settings_sheet.dart';
import '../snackbar.dart';

/// What the backup screens use.
class ProgressBackupServices {
  final ProgressBackupRepository repository;
  final BackupFiles files;

  /// Before the app closes for a restoration: the audio stops.
  final Future<void> Function() beforeRestore;

  /// Once restored: the reminders follow the restored settings.
  final Future<void> Function() afterRestore;

  const ProgressBackupServices({
    required this.repository,
    required this.files,
    required this.beforeRestore,
    required this.afterRestore,
  });

  static ProgressBackupServices get registered =>
      locator<ProgressBackupServices>();
}

/// Saves the progress to a file, or takes it back from one.
Future<void> showProgressBackupSheet(
  BuildContext context, {
  ProgressBackupServices? services,
}) {
  final l = AppLocalizations.of(context)!;
  return showSettingsSheet<void>(
    context: context,
    title: l.backupTitle,
    subtitle: l.backupExplanation,
    builder: (_) =>
        _BackupChoices(services ?? ProgressBackupServices.registered),
  );
}

class _BackupChoices extends StatefulWidget {
  final ProgressBackupServices services;

  const _BackupChoices(this.services);

  @override
  State<_BackupChoices> createState() => _BackupChoicesState();
}

class _BackupChoicesState extends State<_BackupChoices> {
  final GlobalKey _saveKey = GlobalKey();
  bool _busy = false;

  ProgressBackupRepository get _repository => widget.services.repository;
  BackupFiles get _files => widget.services.files;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Where the share sheet comes from, required by iOS.
  Rect _origin() {
    final box = _saveKey.currentContext!.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context)!;
    final bool saved;
    try {
      final path = await _repository.create();
      if (!mounted) return;
      saved = await _files.share(path, _origin());
      if (saved) await _repository.markSaved();
    } catch (e) {
      debugPrint('ProgressBackup: not saved — $e');
      if (mounted) {
        CustomSnackbar.showErrorSnackbar(
          context,
          l.backupSaveFailed,
          duration: 4,
        );
      }
      return;
    }
    if (saved && mounted) {
      CustomSnackbar.showSuccessSnackbar(context, l.backupSaved);
    }
  }

  Future<void> _restore() async {
    final l = AppLocalizations.of(context)!;
    final OpenedBackup backup;
    final ProgressSummary current;
    try {
      final path = await _files.pick();
      if (path == null) return;
      backup = await _repository.open(path);
      current = await _repository.current();
    } catch (e) {
      debugPrint('ProgressBackup: not opened — $e');
      if (mounted) {
        final newer = e is BackupException && e.error == BackupError.newer;
        CustomSnackbar.showErrorSnackbar(
          context,
          newer ? l.backupNewer : l.backupUnreadable,
          duration: 6,
        );
      }
      return;
    } finally {
      await _files.clear();
    }
    final agreed =
        mounted &&
        (await showDialog<bool>(
              context: context,
              builder: (_) => _ConfirmRestore(backup, current),
            ) ??
            false);
    if (!agreed || !mounted) {
      await _repository.discard(backup);
      return;
    }
    await restoreProgress(context, widget.services, backup);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final last = _repository.lastSavedAt;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          key: _saveKey,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: shape,
          ),
          onPressed: _busy ? null : () => _run(_save),
          icon: const Icon(Icons.ios_share_rounded),
          label: Text(l.backupSave, textAlign: TextAlign.center),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: shape,
          ),
          onPressed: _busy ? null : () => _run(_restore),
          icon: const Icon(Icons.settings_backup_restore_rounded),
          label: Text(l.backupRestore, textAlign: TextAlign.center),
        ),
        const SizedBox(height: 14),
        Text(
          last == null
              ? l.backupNever
              : l.backupLast(ReadingGoalFormatting.dateTime(context, last)),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}

/// Closes the app, restores [backup] and opens the app again, then says how
/// it went.
Future<void> restoreProgress(
  BuildContext context,
  ProgressBackupServices services,
  OpenedBackup backup,
) async {
  var restored = false;
  await AppRestart.run(context, () async {
    try {
      await services.beforeRestore();
      await services.repository.restore(backup);
      restored = true;
    } catch (e) {
      // Everything was put back: the app opens again as it was.
      debugPrint('ProgressBackup: not restored — $e');
      await services.repository.discard(backup);
    }
  });
  // The context of the new app: the old one is gone.
  final home = AppRoutes.navigatorKey.currentContext;
  if (home != null && home.mounted) {
    await showDialog<void>(
      context: home,
      builder: (_) => _RestoreResult(restored: restored),
    );
  }
  if (restored) await services.afterRestore();
}

class _ConfirmRestore extends StatelessWidget {
  final OpenedBackup backup;
  final ProgressSummary current;

  const _ConfirmRestore(this.backup, this.current);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final lastActivity = current.lastActivity;
    // With the time: both may be of the same day.
    final format = DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    ).add_Hm();
    String day(DateTime date) => format.format(date.toLocal());
    return AlertDialog(
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        l.backupConfirmTitle,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Progress(l.backupFileDate(day(backup.createdAt)), backup.summary),
          const SizedBox(height: 14),
          if (lastActivity == null)
            Text(l.backupPhoneEmpty)
          else ...[
            _Progress(l.backupPhoneDate(day(lastActivity)), current),
            const SizedBox(height: 14),
            Text(
              [
                if (backup.createdAt.isBefore(lastActivity)) l.backupOlder,
                l.backupReplaces,
              ].join(' '),
              style: TextStyle(color: colorScheme.errorInk),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            l.cancel,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            lastActivity == null
                ? l.backupRestoreAction
                : l.backupReplaceAction,
            style: TextStyle(
              color: lastActivity == null ? null : colorScheme.errorInk,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// A progress in one title and its figures.
class _Progress extends StatelessWidget {
  final String title;
  final ProgressSummary summary;

  const _Progress(this.title, this.summary);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        for (final figure in [
          l.backupGoals(summary.goals),
          l.backupBookmarks(summary.bookmarks),
          l.backupAnswers(summary.answers),
        ])
          Text('• $figure'),
      ],
    );
  }
}

class _RestoreResult extends StatelessWidget {
  final bool restored;

  const _RestoreResult({required this.restored});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return AlertDialog(
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: Icon(
        restored ? Icons.check_circle_rounded : Icons.error_outline_rounded,
        color: restored ? colorScheme.primaryInk : colorScheme.errorInk,
        size: 36,
      ),
      title: Text(
        restored ? l.backupRestoredTitle : l.backupFailedTitle,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      content: Text(
        restored ? l.backupRestoredBody : l.backupFailedBody,
        textAlign: TextAlign.center,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.close),
        ),
      ],
    );
  }
}
