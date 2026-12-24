import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../../../domain/repositories/progress_backup_repository.dart';
import '../../../service_locator.dart';
import 'progress_backup_sheet.dart';

/// After a medal or a khatm: a quiet way to the backup file, shown only when
/// none was saved lately.
class BackupReminderButton extends StatelessWidget {
  final String label;
  final Color? color;

  const BackupReminderButton({super.key, required this.label, this.color});

  static const Duration _recent = Duration(days: 30);

  /// Screens tested alone have no backup.
  static bool get _due {
    if (!locator.isRegistered<ProgressBackupServices>()) return false;
    final ProgressBackupRepository repository =
        ProgressBackupServices.registered.repository;
    final last = repository.lastSavedAt;
    return last == null || clock.now().difference(last) > _recent;
  }

  @override
  Widget build(BuildContext context) {
    if (!_due) return const SizedBox.shrink();
    return TextButton.icon(
      style: TextButton.styleFrom(foregroundColor: color),
      onPressed: () => showProgressBackupSheet(context),
      icon: const Icon(Icons.save_alt_rounded, size: 18),
      label: Text(label, textAlign: TextAlign.center),
    );
  }
}
