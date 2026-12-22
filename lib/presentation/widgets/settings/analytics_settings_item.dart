import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/analytics_consent_cubit.dart';
import 'settings_menu_item.dart';

/// Settings switch of the usage statistics: agreeing or changing one's mind
/// takes one touch.
class AnalyticsSettingsItem extends StatelessWidget {
  const AnalyticsSettingsItem({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final cubit = context.watch<AnalyticsConsentCubit>();
    final enabled = cubit.state == AnalyticsConsent.granted;
    // One node for screen readers: the row is the switch.
    return MergeSemantics(
      child: Semantics(
        // Without it, VoiceOver announces the switch as dimmed.
        enabled: true,
        toggled: enabled,
        child: SettingsMenuItem(
          icon: Icons.insights_outlined,
          title: l.analyticsSetting,
          subtitle: l.analyticsSettingSubtitle,
          value: enabled ? l.enabled : l.disabled,
          onTap: () => cubit.answer(agreed: !enabled),
          trailing: ExcludeSemantics(
            child: IgnorePointer(
              child: Switch.adaptive(value: enabled, onChanged: (_) {}),
            ),
          ),
        ),
      ),
    );
  }
}
