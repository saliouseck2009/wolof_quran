import 'package:flutter/material.dart';

import '../../../domain/repositories/audio_cache_repository.dart';
import '../../../domain/repositories/kept_recitations_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';
import 'settings_menu_item.dart';

/// Changes the answer of `KeptRecitationsPrompt`.
class KeptRecitationsSettingsItem extends StatefulWidget {
  const KeptRecitationsSettingsItem({super.key});

  /// Nothing to set before the question was asked: it comes with the first
  /// recitation heard.
  static bool get isAvailable =>
      locator.isRegistered<KeptRecitationsRepository>() &&
      locator<KeptRecitationsRepository>().keepsListened != null;

  @override
  State<KeptRecitationsSettingsItem> createState() =>
      _KeptRecitationsSettingsItemState();
}

class _KeptRecitationsSettingsItemState
    extends State<KeptRecitationsSettingsItem> {
  final KeptRecitationsRepository _repository =
      locator<KeptRecitationsRepository>();

  bool get _isKept => _repository.keepsListened ?? false;

  Future<void> _toggle() async {
    // The answer is written at once, the files are looked at after.
    final done = _repository.setKeepsListened(!_isKept);
    setState(() {});
    await done;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final megabytes = locator.isRegistered<AudioCacheRepository>()
        ? locator<AudioCacheRepository>().limitMegabytes
        : 300;
    // One node for screen readers: the row is the switch.
    return MergeSemantics(
      child: Semantics(
        enabled: true,
        toggled: _isKept,
        child: SettingsMenuItem(
          icon: Icons.inventory_2_outlined,
          title: localizations.keptRecitationsSetting,
          subtitle: localizations.keptRecitationsSettingSubtitle(megabytes),
          value: _isKept ? localizations.enabled : localizations.disabled,
          onTap: _toggle,
          trailing: ExcludeSemantics(
            child: IgnorePointer(
              child: Switch.adaptive(value: _isKept, onChanged: (_) {}),
            ),
          ),
        ),
      ),
    );
  }
}
