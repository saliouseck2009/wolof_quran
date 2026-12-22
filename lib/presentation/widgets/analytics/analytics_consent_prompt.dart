import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/analytics_consent_cubit.dart';
import '../../views/privacy_policy_page.dart';
import '../settings/settings_sheet.dart';

/// Asks once, when the app opens, whether usage statistics may be sent.
/// Closing the sheet without an answer sends nothing and asks again at the
/// next launch.
class AnalyticsConsentPrompt extends StatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState>? navigatorKey;

  const AnalyticsConsentPrompt({
    super.key,
    required this.child,
    this.navigatorKey,
  });

  @override
  State<AnalyticsConsentPrompt> createState() => _AnalyticsConsentPromptState();
}

class _AnalyticsConsentPromptState extends State<AnalyticsConsentPrompt> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  void _ask() {
    if (!mounted) return;
    final cubit = context.read<AnalyticsConsentCubit>();
    if (cubit.state != AnalyticsConsent.undecided) return;
    final navigator =
        (widget.navigatorKey ?? AppRoutes.navigatorKey).currentContext;
    if (navigator == null) return;
    showAnalyticsConsentSheet(navigator, cubit);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<void> showAnalyticsConsentSheet(
  BuildContext context,
  AnalyticsConsentCubit cubit,
) {
  final l = AppLocalizations.of(context)!;
  return showSettingsSheet<void>(
    context: context,
    title: l.analyticsConsentTitle,
    subtitle: l.analyticsConsentBody,
    builder: (_) => _ConsentChoices(cubit),
  );
}

class _ConsentChoices extends StatelessWidget {
  final AnalyticsConsentCubit cubit;

  const _ConsentChoices(this.cubit);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    // Both answers look the same: neither is pushed.
    final style = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      shape: const StadiumBorder(),
      foregroundColor: colorScheme.onSurface,
      side: BorderSide(color: colorScheme.outline),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    );
    void answer(bool agreed) {
      cubit.answer(agreed: agreed);
      Navigator.of(context).pop();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (icon, text) in [
          (Icons.insights_outlined, l.analyticsConsentCollected),
          (Icons.lock_outline_rounded, l.analyticsConsentNever),
          (Icons.tune_rounded, l.analyticsConsentChange),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 22, color: colorScheme.onSurface),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton(
          style: style,
          onPressed: () => answer(true),
          child: Text(l.analyticsConsentAccept),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          style: style,
          onPressed: () => answer(false),
          child: Text(l.analyticsConsentRefuse),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () =>
              Navigator.of(context).pushNamed(PrivacyPolicyPage.routeName),
          child: Text(l.privacyPolicy),
        ),
      ],
    );
  }
}
