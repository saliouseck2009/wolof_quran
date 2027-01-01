import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/analytics/analytics.dart';
import '../../core/config/app_links.dart';
import '../../l10n/generated/app_localizations.dart';

/// Opens the share sheet of the phone with a word about the app and the link
/// to get it. [context] is the one of the button: on iPad, the sheet points
/// at it and does not open without a position.
Future<void> shareApp(BuildContext context) async {
  final box = context.findRenderObject() as RenderBox?;
  final result = await Share.share(
    '${AppLocalizations.of(context)!.supportShareText}\n\n'
    '${AppLinks.downloadPageUrl}',
    sharePositionOrigin: box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null,
  );
  analytics.logEvent(AnalyticsEvents.contentShare, {
    'content': 'app',
    'status': result.status.name,
  });
}
