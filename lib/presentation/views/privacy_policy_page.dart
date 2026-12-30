import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_links.dart';
import '../../core/config/contact.dart';
import '../../core/config/theme/readable_inks.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_constraint.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/seasonal/night_sky.dart';

/// The same text as `docs/confidentialite/index.html`, the page online: a test
/// compares them.
class PrivacyPolicyPage extends StatelessWidget {
  static const String routeName = '/privacy-policy';
  static const String _lastUpdated = '29/12/2026';
  static const String _publisherName = 'Saliou Seck';

  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    // Reusable text styles
    final sectionTitleStyle = textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w700,
      color: colorScheme.onSurface,
      height: 1.4,
    );
    final bodyStyle = textTheme.bodyMedium?.copyWith(
      color: colorScheme.onSurfaceVariant,
      height: 1.7,
    );
    final divider = Divider(
      color: colorScheme.outlineVariant.withValues(alpha: 0.4),
      height: 40,
    );

    final sections = [
      (
        localizations.privacyPolicyLocalDataTitle,
        localizations.privacyPolicyLocalDataBody,
      ),
      (
        localizations.privacyPolicyInternetTitle,
        localizations.privacyPolicyInternetBody,
      ),
      (
        localizations.privacyPolicyAnalyticsTitle,
        localizations.privacyPolicyAnalyticsBody,
      ),
      (
        localizations.privacyPolicyRetentionTitle,
        localizations.privacyPolicyRetentionBody(contactEmail),
      ),
      (
        localizations.privacyPolicyMessagesTitle,
        localizations.privacyPolicyMessagesBody,
      ),
      (
        localizations.privacyPolicyPermissionsTitle,
        localizations.privacyPolicyPermissionsBody,
      ),
      (
        localizations.privacyPolicyThirdPartyTitle,
        localizations.privacyPolicyThirdPartyBody,
      ),
      (
        localizations.privacyPolicyChildrenTitle,
        localizations.privacyPolicyChildrenBody,
      ),
      (
        localizations.privacyPolicyContactTitle,
        localizations.privacyPolicyContactBody(contactEmail),
      ),
    ];

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          localizations.privacyPolicyPageTitle,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: colorScheme.onPrimary,
            fontSize: 18,
          ),
        ),
        backgroundColor: isDark ? colorScheme.surface : colorScheme.primary,
        flexibleSpace: const SeasonalSky(),
        iconTheme: IconThemeData(color: colorScheme.onPrimary),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SingleChildScrollView(
        padding: centredPadding(
          context,
          const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          maxWidth: ContentWidths.reading,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Intro ---
            Icon(
              Icons.verified_user_outlined,
              color: colorScheme.primaryInk,
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              localizations.privacyPolicyIntro,
              style: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w500,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              localizations.privacyPolicyPublisher(_publisherName),
              style: bodyStyle,
            ),
            const SizedBox(height: 2),
            Text(localizations.privacyPolicyAgeRating, style: bodyStyle),
            const SizedBox(height: 2),
            Text(
              localizations.privacyPolicyLastUpdated(_lastUpdated),
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),

            for (final (title, body) in sections) ...[
              divider,
              Text(title, style: sectionTitleStyle),
              const SizedBox(height: 8),
              Text(body, style: bodyStyle),
            ],

            const SizedBox(height: 32),

            // --- Online policy link ---
            Center(
              child: TextButton.icon(
                onPressed: () => _openOnlinePolicy(localizations.localeName),
                icon: Icon(
                  Icons.open_in_new,
                  size: 16,
                  color: colorScheme.primaryInk,
                ),
                label: Text(
                  localizations.privacyPolicyOnlineVersion,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.primaryInk,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Future<void> _openOnlinePolicy(String language) async {
    final uri = Uri.parse(
      AppLinks.privacyPolicyUrl,
    ).replace(queryParameters: {'lang': language});
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
