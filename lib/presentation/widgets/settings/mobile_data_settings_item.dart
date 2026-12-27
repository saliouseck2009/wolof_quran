import 'package:flutter/material.dart';

import '../../../domain/repositories/listening_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';
import 'settings_menu_item.dart';

/// Changes the answer given the first time something was heard on mobile data.
class MobileDataSettingsItem extends StatefulWidget {
  const MobileDataSettingsItem({super.key});

  /// Nothing to set while a surah must be downloaded first.
  static bool get isAvailable =>
      locator.isRegistered<ListeningRepository>() &&
      locator<ListeningRepository>().isOn;

  @override
  State<MobileDataSettingsItem> createState() => _MobileDataSettingsItemState();
}

class _MobileDataSettingsItemState extends State<MobileDataSettingsItem> {
  final ListeningRepository _repository = locator<ListeningRepository>();

  Future<void> _toggle() async {
    await _repository.allowMobileData(!_repository.isMobileDataAllowed);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final isAllowed = _repository.isMobileDataAllowed;
    // One node for screen readers: the row is the switch.
    return MergeSemantics(
      child: Semantics(
        enabled: true,
        toggled: isAllowed,
        child: SettingsMenuItem(
          icon: Icons.network_cell_rounded,
          title: localizations.mobileDataSetting,
          subtitle: localizations.mobileDataSettingSubtitle,
          value: isAllowed ? localizations.enabled : localizations.disabled,
          onTap: _toggle,
          trailing: ExcludeSemantics(
            child: IgnorePointer(
              child: Switch.adaptive(value: isAllowed, onChanged: (_) {}),
            ),
          ),
        ),
      ),
    );
  }
}
