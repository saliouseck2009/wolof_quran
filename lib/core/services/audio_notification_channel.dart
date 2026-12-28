import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../l10n/generated/app_localizations.dart';
import '../config/localization/localization_service.dart';

/// The name of the app in one of its languages, French by default.
String appNameIn(String languageCode) => lookupAppLocalizations(
  LocalizationService.getLocaleFromLanguageCode(languageCode),
).appTitle;

/// The line of the listening in the notification settings of Android.
///
/// audio_service creates the channel at the first listening and never touches
/// it again: its name would stay the one of the day it was created.
abstract final class AudioNotificationChannel {
  /// Never to be changed: the settings the person chose are tied to it.
  static const String id = 'com.saliouseck.wolofquran.audio';

  static String nameIn(String languageCode) {
    final name = appNameIn(languageCode);
    return languageCode == 'ar' ? name : '$name Audio';
  }

  /// Gives the channel its name in [languageCode], and changes nothing else:
  /// a channel that is not there yet is left to audio_service.
  static Future<void> rename(
    String languageCode, {
    AndroidFlutterLocalNotificationsPlugin? android,
  }) async {
    try {
      final plugin =
          android ??
          FlutterLocalNotificationsPlugin()
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
      if (plugin == null) return;
      final name = nameIn(languageCode);
      for (final channel
          in await plugin.getNotificationChannels() ??
              const <AndroidNotificationChannel>[]) {
        if (channel.id != id || channel.name == name) continue;
        // Creating a channel again under the same id only updates its name;
        // what the person set, importance included, is given back as it is.
        await plugin.createNotificationChannel(
          AndroidNotificationChannel(
            channel.id,
            name,
            description: channel.description,
            groupId: channel.groupId,
            importance: channel.importance,
            bypassDnd: channel.bypassDnd,
            playSound: channel.playSound,
            sound: channel.sound,
            enableVibration: channel.enableVibration,
            vibrationPattern: channel.vibrationPattern,
            enableLights: channel.enableLights,
            ledColor: channel.ledColor,
            showBadge: channel.showBadge,
            audioAttributesUsage: channel.audioAttributesUsage,
          ),
        );
      }
    } on Object catch (e) {
      // Only a name: never a reason to disturb the listening.
      debugPrint('Audio notification channel: $e');
    }
  }
}
