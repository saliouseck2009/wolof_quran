import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';
import '../../utils/reading_goal_formatting.dart';
import '../settings/settings_menu_item.dart';
import 'progress_backup_sheet.dart';

/// Settings entry of the backup file, with the date of the last one.
class ProgressBackupSettingsItem extends StatefulWidget {
  const ProgressBackupSettingsItem({super.key});

  @override
  State<ProgressBackupSettingsItem> createState() =>
      _ProgressBackupSettingsItemState();
}

class _ProgressBackupSettingsItemState
    extends State<ProgressBackupSettingsItem> {
  Future<void> _open() async {
    await showProgressBackupSheet(context);
    // The date of the last file may have changed.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!locator.isRegistered<ProgressBackupServices>()) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context)!;
    final last = ProgressBackupServices.registered.repository.lastSavedAt;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SettingsMenuItem(
        icon: Icons.save_alt_rounded,
        title: l.backupTitle,
        subtitle: l.backupSubtitle,
        value: last == null
            ? l.backupNever
            : l.backupLast(ReadingGoalFormatting.dateTime(context, last)),
        onTap: _open,
        showArrow: true,
      ),
    );
  }
}
